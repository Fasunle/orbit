import { v2 as cloudinary } from 'cloudinary';

import type { AppConfig } from '../../config/app-config';
import { type Env, parseEnv } from '../../config/env.schema';
import { CloudinaryMediaProvider, FakeMediaProvider } from './media.provider';

function configFor(overrides: Record<string, string> = {}): AppConfig {
  const env = parseEnv({
    DATABASE_URL: 'postgres://x',
    REDIS_URL: 'redis://x',
    JWT_ACCESS_SECRET: 's'.repeat(40),
    HASH_PEPPER: 'p'.repeat(40),
    DATA_ENCRYPTION_KEY: Buffer.alloc(32, 1).toString('base64'),
    CLOUDINARY_CLOUD_NAME: 'demo-cloud',
    CLOUDINARY_API_KEY: '123456789012345',
    ...overrides,
  });
  return { get: <K extends keyof Env>(k: K) => env[k] } as AppConfig;
}

const PUBLIC_ID = 'orbit/test/users/u1/profile/p1';

const flipLastChar = (s: string) => s.slice(0, -1) + (s.endsWith('0') ? '1' : '0');

describe('CloudinaryMediaProvider', () => {
  afterEach(() => jest.restoreAllMocks());

  it('signs an authenticated upload for the chosen public id', () => {
    const provider = new CloudinaryMediaProvider(configFor({ CLOUDINARY_UPLOAD_PRESET: 'orbit_profile' }));
    const before = Date.now();
    const signed = provider.signImageUpload({ publicId: PUBLIC_ID, tags: ['profile', 'v1'] });

    expect(signed.uploadUrl).toBe('https://api.cloudinary.com/v1_1/demo-cloud/image/upload');
    expect(signed.fields).toMatchObject({
      public_id: PUBLIC_ID,
      type: 'authenticated',
      overwrite: 'false',
      upload_preset: 'orbit_profile',
      tags: 'profile,v1',
      api_key: '123456789012345',
    });
    expect(Number(signed.fields.timestamp) * 1000).toBeGreaterThanOrEqual(Math.floor(before / 1000) * 1000);
    expect(signed.expiresAt.getTime()).toBeGreaterThanOrEqual(before + 1800 * 1000);
    expect(signed.fields.signature).toMatch(/^[0-9a-f]{40}$/);
  });

  it('omits optional fields when not configured', () => {
    const signed = new CloudinaryMediaProvider(configFor()).signImageUpload({ publicId: PUBLIC_ID });
    expect(signed.fields).not.toHaveProperty('upload_preset');
    expect(signed.fields).not.toHaveProperty('tags');
  });

  it('uses sha256 signatures when configured', () => {
    const signed = new CloudinaryMediaProvider(
      configFor({ CLOUDINARY_SIGNATURE_ALGORITHM: 'sha256' }),
    ).signImageUpload({ publicId: PUBLIC_ID });
    expect(signed.fields.signature).toMatch(/^[0-9a-f]{64}$/);
  });

  describe('isAuthenticUpload', () => {
    const fake = new FakeMediaProvider(configFor());

    it('accepts the signature Cloudinary returns', () => {
      expect(fake.isAuthenticUpload(fake.simulateUpload(PUBLIC_ID, 1700000000))).toBe(true);
    });

    it('rejects a tampered version, public id or signature', () => {
      const asset = fake.simulateUpload(PUBLIC_ID, 1700000000);
      expect(fake.isAuthenticUpload({ ...asset, version: 1700000001 })).toBe(false);
      expect(fake.isAuthenticUpload({ ...asset, publicId: `${PUBLIC_ID}x` })).toBe(false);
      expect(fake.isAuthenticUpload({ ...asset, signature: flipLastChar(asset.signature) })).toBe(false);
      expect(fake.isAuthenticUpload({ ...asset, signature: 'short' })).toBe(false);
    });

    it('rejects uploads signed with another secret', () => {
      const other = new FakeMediaProvider(configFor({ CLOUDINARY_API_SECRET: 'a-different-secret' }));
      expect(fake.isAuthenticUpload(other.simulateUpload(PUBLIC_ID, 1700000000))).toBe(false);
    });
  });

  it('builds signed, versioned delivery URLs per variant', () => {
    const provider = new CloudinaryMediaProvider(configFor());
    const display = provider.imageUrl(PUBLIC_ID, 42, 'display');
    const thumb = provider.imageUrl(PUBLIC_ID, 42, 'thumb');
    const moderation = provider.imageUrl(PUBLIC_ID, 42, 'moderation');

    expect(display).toMatch(
      /^https:\/\/res\.cloudinary\.com\/demo-cloud\/image\/authenticated\/s--[\w-]{8}--\//,
    );
    expect(display).toContain('c_fill,g_face,h_1350,w_1080');
    expect(display).toContain(`/v42/${PUBLIC_ID}`);
    expect(thumb).toContain('c_thumb,g_face,h_240,w_240');
    expect(moderation).toContain('c_limit,h_1600,w_1600');
    expect(new Set([display, thumb, moderation]).size).toBe(3);
  });

  describe('fetchImage', () => {
    it('downloads the moderation rendition', async () => {
      const fetchMock = jest
        .spyOn(global, 'fetch')
        .mockResolvedValue(new Response(Buffer.from('jpeg-bytes'), { status: 200 }));
      const provider = new CloudinaryMediaProvider(configFor());

      await expect(provider.fetchImage(PUBLIC_ID, 3)).resolves.toEqual(Buffer.from('jpeg-bytes'));
      expect(fetchMock).toHaveBeenCalledWith(
        provider.imageUrl(PUBLIC_ID, 3, 'moderation'),
        expect.anything(),
      );
    });

    it('fails with PROVIDER_ERROR on HTTP errors', async () => {
      jest.spyOn(global, 'fetch').mockResolvedValue(new Response('nope', { status: 404 }));
      await expect(new CloudinaryMediaProvider(configFor()).fetchImage(PUBLIC_ID, 3)).rejects.toMatchObject({
        code: 'PROVIDER_ERROR',
      });
    });
  });

  describe('destroy', () => {
    it.each(['ok', 'not found'])('treats "%s" as success', async (result) => {
      const destroy = jest.spyOn(cloudinary.uploader, 'destroy').mockResolvedValue({ result });
      await new CloudinaryMediaProvider(configFor()).destroy(PUBLIC_ID);
      expect(destroy).toHaveBeenCalledWith(
        PUBLIC_ID,
        expect.objectContaining({ type: 'authenticated', resource_type: 'image', invalidate: true }),
      );
    });

    it('throws on any other result so the job retries', async () => {
      jest.spyOn(cloudinary.uploader, 'destroy').mockResolvedValue({ result: 'error' });
      await expect(new CloudinaryMediaProvider(configFor()).destroy(PUBLIC_ID)).rejects.toMatchObject({
        code: 'PROVIDER_ERROR',
      });
    });
  });
});

describe('FakeMediaProvider', () => {
  it('serves a JPEG and records deletions without network calls', async () => {
    const fake = new FakeMediaProvider(configFor());
    const image = await fake.fetchImage();
    expect(image.subarray(0, 2)).toEqual(Buffer.from([0xff, 0xd8]));
    await fake.destroy(PUBLIC_ID);
    expect(fake.destroyed).toEqual([PUBLIC_ID]);
  });
});
