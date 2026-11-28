// The storage driver is frozen at module load, so this suite must set the env
// var before the app modules are imported (vi.hoisted runs before hoisted imports).
const setup = vi.hoisted(() => {
  process.env.STORAGE_DRIVER = 'mongo';
});

import { afterAll, afterEach, beforeAll, describe, expect, it, vi } from 'vitest';
import { api, authHeader, registerUser } from './helpers';
import { createOffer, sampleOffer, setupActors } from './factories';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';

void setup;

const PDF = Buffer.from('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n%%EOF\n');

interface SignedUpload {
  url: string;
  key: string;
  status: string;
  expiresAt: string;
}

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(disconnectTestMongo);

async function signAndUpload(token: string): Promise<SignedUpload> {
  const signedResponse = await api()
    .post('/api/v1/uploads/cv/sign')
    .set('Authorization', authHeader(token))
    .send({ fileName: 'cv.pdf', contentType: 'application/pdf', size: PDF.length });
  expect(signedResponse.status).toBe(200);
  const signed = signedResponse.body as SignedUpload;

  const uploaded = await api()
    .put(signed.url)
    .set('Content-Type', 'application/pdf')
    .send(PDF);
  expect(uploaded.status).toBe(200);
  expect(uploaded.body).toEqual({ key: signed.key, status: 'completed' });

  return signed;
}

describe('signed CV uploads with the mongo storage driver', () => {
  it('stores CV bytes in the database and serves them back without touching the disk', async () => {
    const student = await registerUser();
    const signed = await signAndUpload(student.accessToken);

    const downloaded = await api()
      .get(`/api/v1/uploads/cv/${signed.key}`)
      .set('Authorization', authHeader(student.accessToken));
    expect(downloaded.status).toBe(200);
    expect(downloaded.headers['content-type']).toContain('application/pdf');
    expect(Buffer.from(downloaded.body)).toEqual(PDF);

    // The upload document now carries the bytes (mongo driver), enabling serverless deploys.
    const { UploadModel } = await import('../src/modules/uploads/upload.model');
    const stored = (await UploadModel.findOne({ key: signed.key }).lean().exec()) as unknown as {
      data?: Buffer;
    };
    const raw = stored?.data as unknown as { buffer?: Uint8Array } | undefined;
    expect(Buffer.from(raw?.buffer ?? Buffer.alloc(0))).toEqual(PDF);
  });

  it('accepts applications referencing a mongo-stored cvKey', async () => {
    const actors = await setupActors('upload-mongo');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const signed = await signAndUpload(actors.student.accessToken);

    const created = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ offerId: offer.id, cvKey: signed.key });
    expect(created.status).toBe(201);
    expect(created.body.cvKey).toBe(signed.key);
    expect(created.body.cvUrl).toBe(`/api/v1/uploads/cv/${signed.key}`);

    // The company recruiter can read the CV back from Atlas storage.
    const recruiterDownload = await api()
      .get(`/api/v1/uploads/cv/${signed.key}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(recruiterDownload.status).toBe(200);
    expect(Buffer.from(recruiterDownload.body)).toEqual(PDF);
  });
});
