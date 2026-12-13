import { Injectable } from '@nestjs/common';

import { AppConfig } from '../../config/app-config';

export interface SignedUpload {
  url: string;
  method: 'PUT';
  headers: Record<string, string>;
  expiresAt: Date;
}

/** Private object storage (S3 / Spaces / R2) with signed URLs. Chosen by `STORAGE_PROVIDER`. */
export abstract class StorageProvider {
  abstract signedUploadUrl(key: string, contentType: string, maxBytes: number): Promise<SignedUpload>;
  abstract signedDownloadUrl(key: string, ttlSeconds?: number): Promise<string>;
  abstract getObject(key: string): Promise<Buffer>;
  abstract putObject(key: string, body: Buffer, contentType: string): Promise<void>;
  abstract deleteObject(key: string): Promise<void>;
  /** Public CDN URL for approved, non-sensitive objects. */
  abstract publicUrl(key: string): string;
}

/** In-memory store; URLs point at a non-existent local host and are only meant for assertions. */
@Injectable()
export class FakeStorageProvider extends StorageProvider {
  readonly objects = new Map<string, { body: Buffer; contentType: string }>();

  constructor(private readonly config: AppConfig) {
    super();
  }

  signedUploadUrl(key: string, contentType: string): Promise<SignedUpload> {
    return Promise.resolve({
      url: `${this.config.get('PUBLIC_BASE_URL')}/fake-storage/${encodeURIComponent(key)}`,
      method: 'PUT',
      headers: { 'Content-Type': contentType },
      expiresAt: new Date(Date.now() + 15 * 60_000),
    });
  }

  signedDownloadUrl(key: string): Promise<string> {
    return Promise.resolve(
      `${this.config.get('PUBLIC_BASE_URL')}/fake-storage/${encodeURIComponent(key)}?signed=1`,
    );
  }

  getObject(key: string): Promise<Buffer> {
    const obj = this.objects.get(key);
    return obj ? Promise.resolve(obj.body) : Promise.reject(new Error(`No object ${key}`));
  }

  putObject(key: string, body: Buffer, contentType: string): Promise<void> {
    this.objects.set(key, { body, contentType });
    return Promise.resolve();
  }

  deleteObject(key: string): Promise<void> {
    this.objects.delete(key);
    return Promise.resolve();
  }

  publicUrl(key: string): string {
    return `${this.config.get('CDN_BASE_URL') ?? this.config.get('PUBLIC_BASE_URL') + '/fake-cdn'}/${key}`;
  }
}
