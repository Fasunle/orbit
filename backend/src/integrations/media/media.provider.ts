import { timingSafeEqual } from 'node:crypto';

import { Injectable, Logger } from '@nestjs/common';
import { v2 as cloudinary } from 'cloudinary';

import { AppError } from '../../common/errors/app-error';
import { AppConfig } from '../../config/app-config';

/** Formats clients may upload. HEIC is accepted and delivered as JPEG/WebP by Cloudinary. */
export const ALLOWED_IMAGE_FORMATS = ['jpg', 'jpeg', 'png', 'heic', 'webp'] as const;

export interface SignedUpload {
  /** POST multipart/form-data here with `file` plus every entry of `fields`. */
  uploadUrl: string;
  /** Exactly the fields that were signed. Send them unchanged. */
  fields: Record<string, string>;
  expiresAt: Date;
}

/** The subset of Cloudinary's upload response the backend needs, as sent back by the client. */
export interface UploadedAsset {
  publicId: string;
  version: number;
  signature: string;
}

export type ImageVariant = 'display' | 'thumb' | 'moderation';

/**
 * Client-side media uploads (Cloudinary). The server never receives file bytes from clients:
 * it signs an upload for a public id it chose, the client uploads directly, then sends back
 * the upload response whose signature the server verifies.
 *
 * Assets are uploaded with `type=authenticated`, so they can only be fetched through signed
 * delivery URLs that this provider generates. Rejected or pending photos are never public.
 */
export abstract class MediaProvider {
  abstract signImageUpload(input: { publicId: string; tags?: string[] }): SignedUpload;
  /** True only if Cloudinary produced this (publicId, version) with our API secret. */
  abstract isAuthenticUpload(asset: UploadedAsset): boolean;
  abstract imageUrl(publicId: string, version: number, variant: ImageVariant): string;
  /** Downloads a size-limited JPEG rendition for moderation and face checks. */
  abstract fetchImage(publicId: string, version: number): Promise<Buffer>;
  abstract destroy(publicId: string): Promise<void>;
}

const VARIANTS: Record<ImageVariant, object[]> = {
  display: [
    { width: 1080, height: 1350, crop: 'fill', gravity: 'face' },
    { quality: 'auto', fetch_format: 'auto' },
  ],
  thumb: [
    { width: 240, height: 240, crop: 'thumb', gravity: 'face' },
    { quality: 'auto', fetch_format: 'auto' },
  ],
  // Rekognition accepts up to 5 MB; this keeps typical photos around 300 KB.
  moderation: [
    { width: 1600, height: 1600, crop: 'limit' },
    { quality: 80, format: 'jpg' },
  ],
};

@Injectable()
export class CloudinaryMediaProvider extends MediaProvider {
  protected readonly logger = new Logger('Media');
  protected readonly credentials: { cloud_name: string; api_key: string; api_secret: string };

  constructor(protected readonly config: AppConfig) {
    super();
    this.credentials = {
      cloud_name: config.get('CLOUDINARY_CLOUD_NAME'),
      api_key: config.get('CLOUDINARY_API_KEY'),
      api_secret: config.get('CLOUDINARY_API_SECRET'),
    };
  }

  signImageUpload(input: { publicId: string; tags?: string[] }): SignedUpload {
    const now = Date.now();
    const params: Record<string, string> = {
      public_id: input.publicId,
      timestamp: String(Math.floor(now / 1000)),
      type: 'authenticated',
      overwrite: 'false',
      allowed_formats: ALLOWED_IMAGE_FORMATS.join(','),
    };
    const preset = this.config.get('CLOUDINARY_UPLOAD_PRESET');
    if (preset) params.upload_preset = preset;
    if (input.tags?.length) params.tags = input.tags.join(',');

    return {
      uploadUrl: `https://api.cloudinary.com/v1_1/${this.credentials.cloud_name}/image/upload`,
      fields: { ...params, api_key: this.credentials.api_key, signature: this.sign(params, 2) },
      // Cloudinary rejects signatures older than one hour; we use a shorter, configurable window.
      expiresAt: new Date(now + this.config.get('MEDIA_UPLOAD_TTL_SECONDS') * 1000),
    };
  }

  isAuthenticUpload(asset: UploadedAsset): boolean {
    // Response signatures use the legacy (v1) string-to-sign: "public_id=..&version=.." + secret.
    const expected = Buffer.from(this.sign({ public_id: asset.publicId, version: String(asset.version) }, 1));
    const given = Buffer.from(asset.signature);
    return given.length === expected.length && timingSafeEqual(given, expected);
  }

  imageUrl(publicId: string, version: number, variant: ImageVariant): string {
    return cloudinary.url(publicId, {
      ...this.credentials,
      secure: true,
      sign_url: true,
      type: 'authenticated',
      resource_type: 'image',
      version,
      transformation: VARIANTS[variant],
    });
  }

  async fetchImage(publicId: string, version: number): Promise<Buffer> {
    const res = await fetch(this.imageUrl(publicId, version, 'moderation'), {
      signal: AbortSignal.timeout(20_000),
    });
    if (!res.ok) throw new AppError('PROVIDER_ERROR', `Could not fetch image (HTTP ${res.status})`);
    return Buffer.from(await res.arrayBuffer());
  }

  async destroy(publicId: string): Promise<void> {
    const result = (await cloudinary.uploader.destroy(publicId, {
      ...this.credentials,
      type: 'authenticated',
      resource_type: 'image',
      invalidate: true,
    })) as { result?: string };
    // "not found" is success for our purposes: the asset is gone either way.
    if (result.result !== 'ok' && result.result !== 'not found') {
      throw new AppError('PROVIDER_ERROR', `Cloudinary destroy failed: ${result.result ?? 'unknown'}`);
    }
  }

  private sign(params: Record<string, string>, signatureVersion: 1 | 2): string {
    const signRequest = cloudinary.utils.api_sign_request as unknown as (
      params: Record<string, string>,
      secret: string,
      algorithm: string,
      version: number,
    ) => string;
    return signRequest(
      params,
      this.credentials.api_secret,
      this.config.get('CLOUDINARY_SIGNATURE_ALGORITHM'),
      signatureVersion,
    );
  }
}

/**
 * Local dev and tests: real Cloudinary signing and URL code with dev credentials, but no
 * network calls. `simulateUpload` produces the response Cloudinary would return, so tests
 * can exercise the full confirm flow.
 */
@Injectable()
export class FakeMediaProvider extends CloudinaryMediaProvider {
  readonly destroyed: string[] = [];
  /** Bytes returned by `fetchImage`; a 1x1 JPEG by default. */
  image: Buffer = Buffer.from(
    '/9j/4AAQSkZJRgABAQAAAQABAAD/2wBDAAgGBgcGBQgHBwcJCQgKDBQNDAsLDBkSEw8UHRofHh0aHBwgJC4nICIsIxwcKDcpLDAxNDQ0Hyc5PTgyPC4zNDL/wAALCAABAAEBAREA/8QAFAABAAAAAAAAAAAAAAAAAAAACf/EABQQAQAAAAAAAAAAAAAAAAAAAAD/2gAIAQEAAD8AKp//2Q==',
    'base64',
  );

  simulateUpload(publicId: string, version = Math.floor(Date.now() / 1000)): UploadedAsset {
    const signRequest = cloudinary.utils.api_sign_request as unknown as (
      params: Record<string, string>,
      secret: string,
      algorithm: string,
      version: number,
    ) => string;
    const signature = signRequest(
      { public_id: publicId, version: String(version) },
      this.credentials.api_secret,
      this.config.get('CLOUDINARY_SIGNATURE_ALGORITHM'),
      1,
    );
    return { publicId, version, signature };
  }

  override fetchImage(): Promise<Buffer> {
    return Promise.resolve(this.image);
  }

  override destroy(publicId: string): Promise<void> {
    this.destroyed.push(publicId);
    return Promise.resolve();
  }
}
