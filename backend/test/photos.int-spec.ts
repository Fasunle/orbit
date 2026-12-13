import { v2 as cloudinary } from 'cloudinary';

import { Photo, User } from '../src/database/models';
import { type SignedInUser, signUpWithPhone } from './support/factories';
import { createTestApp, eventually, type TestApp } from './support/test-app';

const DEV_SECRET = 'orbit-dev-cloudinary-secret';

describe('photos (client-side Cloudinary uploads)', () => {
  let t: TestApp;
  let user: SignedInUser;

  beforeAll(async () => {
    t = await createTestApp();
  });
  beforeEach(async () => {
    await t.reset();
    user = await signUpWithPhone(t);
  });
  afterAll(() => t.close());

  async function reserve(auth = user.auth) {
    const res = await t.http.post('/v1/me/photos/upload-signature').set(auth).expect(201);
    return res.body as {
      photoId: string;
      maxBytes: number;
      upload: { uploadUrl: string; fields: Record<string, string>; expiresAt: string };
    };
  }

  /** What Cloudinary returns to the client after a successful upload, plus fields we ignore. */
  function cloudinaryResponse(publicId: string, overrides: Record<string, unknown> = {}) {
    const asset = t.media.simulateUpload(publicId);
    return {
      asset_id: 'b5e6d2b39ba3e0869d67141ba7dba6cf',
      public_id: asset.publicId,
      version: asset.version,
      version_id: '98f52566f43d8e516a486958a45c1eb9',
      signature: asset.signature,
      width: 1080,
      height: 1350,
      format: 'jpg',
      resource_type: 'image',
      created_at: new Date().toISOString(),
      tags: ['profile'],
      bytes: 482_113,
      type: 'authenticated',
      etag: '9f6e2f6c2d0b4b1f0a1c',
      placeholder: false,
      url: 'http://attacker.example/evil.jpg',
      secure_url: 'https://attacker.example/evil.jpg',
      original_filename: 'IMG_2041',
      api_key: '000000000000000',
      ...overrides,
    };
  }

  async function uploadAndConfirm(auth = user.auth) {
    const { photoId, upload } = await reserve(auth);
    const res = await t.http
      .post(`/v1/me/photos/${photoId}/confirm`)
      .set(auth)
      .send(cloudinaryResponse(upload.fields.public_id))
      .expect(200);
    return res.body as {
      id: string;
      status: string;
      position: number;
      urls: { display: string; thumb: string };
    };
  }

  const statusOf = async (id: string) => (await Photo.findByPk(id))!.status;
  const waitForStatus = (id: string, status: string) =>
    eventually(async () => expect(await statusOf(id)).toBe(status));
  /** Asset deletion runs in a BullMQ job. */
  const expectDestroyed = (publicId: string) =>
    eventually(() => Promise.resolve(expect(t.media.destroyed).toContain(publicId)));

  describe('upload signature', () => {
    it('reserves a photo and returns fields signed for an authenticated upload', async () => {
      const { photoId, upload, maxBytes } = await reserve();
      expect(maxBytes).toBe(10 * 1024 * 1024);
      expect(upload.uploadUrl).toBe('https://api.cloudinary.com/v1_1/orbit-dev/image/upload');
      expect(upload.fields).toMatchObject({
        public_id: `orbit/test/users/${user.userId}/profile/${photoId}`,
        type: 'authenticated',
        overwrite: 'false',
        allowed_formats: 'jpg,jpeg,png,heic,webp',
        tags: 'profile',
        api_key: '000000000000000',
      });
      expect(new Date(upload.expiresAt).getTime()).toBeGreaterThan(Date.now());

      // The signature is exactly what Cloudinary itself computes for these params.
      const { signature, api_key: _apiKey, ...signed } = upload.fields;
      const signRequest = cloudinary.utils.api_sign_request as unknown as (
        params: Record<string, string>,
        secret: string,
        algorithm: string,
        version: number,
      ) => string;
      expect(signature).toBe(signRequest(signed, DEV_SECRET, 'sha1', 2));

      const row = (await Photo.findByPk(photoId))!;
      expect(row.uploadedAt).toBeNull();
      expect(row.version).toBeNull();
    });

    it('does not list reservations that were never uploaded', async () => {
      await reserve();
      const res = await t.http.get('/v1/me/photos').set(user.auth).expect(200);
      expect(res.body).toEqual([]);
    });

    it('enforces the photo limit, counting live reservations', async () => {
      await t.settings.set('photos.max', 2);
      await uploadAndConfirm();
      await reserve();
      const res = await t.http.post('/v1/me/photos/upload-signature').set(user.auth).expect(409);
      expect(res.body.error).toMatchObject({ code: 'PHOTO_LIMIT_REACHED', details: { max: 2 } });
    });

    it('frees slots held by expired and abandoned reservations', async () => {
      await t.settings.set('photos.max', 1);
      const { photoId } = await reserve();
      await Photo.update(
        { uploadExpiresAt: new Date(Date.now() - 2 * 3600_000) },
        { where: { id: photoId } },
      );
      await reserve();
      expect(await Photo.findByPk(photoId)).toBeNull();
    });

    it('rate limits signature requests per user', async () => {
      await t.settings.set('photos.uploads_per_hour', 2);
      await reserve();
      await reserve();
      const res = await t.http.post('/v1/me/photos/upload-signature').set(user.auth).expect(429);
      expect(res.body.error.code).toBe('RATE_LIMITED');
    });

    it('requires authentication', async () => {
      await t.http.post('/v1/me/photos/upload-signature').expect(401);
    });
  });

  describe('confirm', () => {
    it('verifies the upload, stores server-built URLs and moderates in the background', async () => {
      const { photoId, upload } = await reserve();
      const res = await t.http
        .post(`/v1/me/photos/${photoId}/confirm`)
        .set(user.auth)
        .send(cloudinaryResponse(upload.fields.public_id))
        .expect(200);

      expect(res.body).toMatchObject({
        id: photoId,
        status: 'pending',
        position: 0,
        width: 1080,
        height: 1350,
        format: 'jpg',
        sizeBytes: 482_113,
      });
      // URLs come from the server (signed, authenticated delivery), never from the client.
      for (const url of [res.body.urls.display, res.body.urls.thumb] as string[]) {
        expect(url).toMatch(
          /^https:\/\/res\.cloudinary\.com\/orbit-dev\/image\/authenticated\/s--[\w-]{8}--\//,
        );
        expect(url).not.toContain('attacker');
      }

      await waitForStatus(photoId, 'approved');
      const row = (await Photo.findByPk(photoId))!;
      expect(row.hasFace).toBe(true);
      expect(row.moderatedAt).toBeInstanceOf(Date);
    });

    it('is idempotent for the same upload and refuses a different one', async () => {
      const { photoId, upload } = await reserve();
      const body = cloudinaryResponse(upload.fields.public_id);
      await t.http.post(`/v1/me/photos/${photoId}/confirm`).set(user.auth).send(body).expect(200);
      await t.http.post(`/v1/me/photos/${photoId}/confirm`).set(user.auth).send(body).expect(200);

      // A genuine but different upload (new version) for an already-confirmed photo.
      const newer = t.media.simulateUpload(upload.fields.public_id, body.version + 1);
      const res = await t.http
        .post(`/v1/me/photos/${photoId}/confirm`)
        .set(user.auth)
        .send({ ...body, version: newer.version, signature: newer.signature })
        .expect(409);
      expect(await Photo.count({ where: { userId: user.userId } })).toBe(1);
      expect(res.body.error.code).toBe('CONFLICT');
    });

    it('rejects a forged signature', async () => {
      const { photoId, upload } = await reserve();
      const res = await t.http
        .post(`/v1/me/photos/${photoId}/confirm`)
        .set(user.auth)
        .send(cloudinaryResponse(upload.fields.public_id, { signature: 'f'.repeat(40) }))
        .expect(422);
      expect(res.body.error).toMatchObject({ code: 'UPLOAD_INVALID', details: { field: 'signature' } });
    });

    it('rejects an upload made for a different photo', async () => {
      const first = await reserve();
      const second = await reserve();
      const res = await t.http
        .post(`/v1/me/photos/${first.photoId}/confirm`)
        .set(user.auth)
        .send(cloudinaryResponse(second.upload.fields.public_id))
        .expect(422);
      expect(res.body.error.details).toEqual({ field: 'public_id' });
    });

    it('discards oversized uploads and deletes the asset', async () => {
      const { photoId, upload } = await reserve();
      const res = await t.http
        .post(`/v1/me/photos/${photoId}/confirm`)
        .set(user.auth)
        .send(cloudinaryResponse(upload.fields.public_id, { bytes: 11 * 1024 * 1024 }))
        .expect(422);
      expect(res.body.error.details).toMatchObject({ maxBytes: 10 * 1024 * 1024 });
      expect((await Photo.findByPk(photoId))?.deletedAt).toBeInstanceOf(Date);
      await expectDestroyed(upload.fields.public_id);
    });

    it('validates the forwarded Cloudinary fields', async () => {
      const { photoId, upload } = await reserve();
      const res = await t.http
        .post(`/v1/me/photos/${photoId}/confirm`)
        .set(user.auth)
        .send(
          cloudinaryResponse(upload.fields.public_id, { format: 'gif', resource_type: 'video', width: 0 }),
        )
        .expect(400);
      const fields = (res.body.error.details.fields as Array<{ field: string }>).map((f) => f.field);
      expect(fields).toEqual(expect.arrayContaining(['format', 'resource_type', 'width']));
    });

    it("hides other users' photos", async () => {
      const { photoId, upload } = await reserve();
      const intruder = await signUpWithPhone(t);
      await t.http
        .post(`/v1/me/photos/${photoId}/confirm`)
        .set(intruder.auth)
        .send(cloudinaryResponse(upload.fields.public_id))
        .expect(404);
      await t.http.delete(`/v1/me/photos/${photoId}`).set(intruder.auth).expect(404);
    });

    it('rejects non-UUID ids', async () => {
      await t.http.post('/v1/me/photos/not-a-uuid/confirm').set(user.auth).send({}).expect(400);
    });
  });

  describe('moderation', () => {
    it('rejects explicit content and deletes the asset', async () => {
      t.face.labels = [{ name: 'Exposed Genitalia', parentName: 'Explicit Nudity', confidence: 98 }];
      const photo = await uploadAndConfirm();
      await waitForStatus(photo.id, 'rejected');
      const row = (await Photo.findByPk(photo.id))!;
      expect(row.rejectionReason).toBe('Not allowed: Explicit Nudity');
      expect(row.position).toBeNull();
      await expectDestroyed(row.publicId);
    });

    it('sends photos without a face to human review', async () => {
      t.face.faces = 0;
      const photo = await uploadAndConfirm();
      await waitForStatus(photo.id, 'in_review');
      expect((await Photo.findByPk(photo.id))?.rejectionReason).toBe('No face detected');
    });

    it('updates profile completeness once photos are approved', async () => {
      const photo = await uploadAndConfirm();
      await waitForStatus(photo.id, 'approved');
      await eventually(async () => {
        const profile = await t.http.get('/v1/me/profile').set(user.auth).expect(200);
        expect(profile.body.completeness).toBe(5);
      });
    });
  });

  describe('list, reorder and delete', () => {
    async function threeApproved() {
      const photos = [await uploadAndConfirm(), await uploadAndConfirm(), await uploadAndConfirm()];
      for (const p of photos) await waitForStatus(p.id, 'approved');
      return photos.map((p) => p.id);
    }

    it('lists photos in position order', async () => {
      const ids = await threeApproved();
      const res = await t.http.get('/v1/me/photos').set(user.auth).expect(200);
      expect(res.body.map((p: { id: string; position: number }) => [p.id, p.position])).toEqual([
        [ids[0], 0],
        [ids[1], 1],
        [ids[2], 2],
      ]);
    });

    it('reorders photos; position 0 becomes the main photo', async () => {
      const [a, b, c] = await threeApproved();
      const res = await t.http
        .put('/v1/me/photos/order')
        .set(user.auth)
        .send({ photoIds: [c, a, b] })
        .expect(200);
      expect(res.body.map((p: { id: string }) => p.id)).toEqual([c, a, b]);
      expect(res.body.map((p: { position: number }) => p.position)).toEqual([0, 1, 2]);
    });

    it('requires the full set of photos when reordering', async () => {
      const [a, b] = await threeApproved();
      const res = await t.http
        .put('/v1/me/photos/order')
        .set(user.auth)
        .send({ photoIds: [b, a] })
        .expect(400);
      expect(res.body.error.details.expected).toHaveLength(3);
    });

    it('deletes a photo, compacts positions and removes the asset', async () => {
      const [a, b, c] = await threeApproved();
      const publicId = (await Photo.findByPk(a))!.publicId;
      await t.http.delete(`/v1/me/photos/${a}`).set(user.auth).expect(204);

      const res = await t.http.get('/v1/me/photos').set(user.auth).expect(200);
      expect(res.body.map((p: { id: string; position: number }) => [p.id, p.position])).toEqual([
        [b, 0],
        [c, 1],
      ]);
      await expectDestroyed(publicId);
    });

    it('keeps a live profile at the minimum number of approved photos', async () => {
      const [a] = await threeApproved();
      await User.update({ status: 'active' }, { where: { id: user.userId } });
      const res = await t.http.delete(`/v1/me/photos/${a}`).set(user.auth).expect(409);
      expect(res.body.error).toMatchObject({ code: 'MIN_PHOTOS_REQUIRED', details: { min: 3 } });

      const fourth = await uploadAndConfirm();
      await waitForStatus(fourth.id, 'approved');
      await t.http.delete(`/v1/me/photos/${a}`).set(user.auth).expect(204);
    });
  });
});
