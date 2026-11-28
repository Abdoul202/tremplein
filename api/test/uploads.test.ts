import { readFile, rm } from 'node:fs/promises';
import path from 'node:path';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { env } from '../src/config/env';
import { MAX_UPLOAD_BYTES } from '../src/modules/uploads/schema';
import { createUploadSignature } from '../src/modules/uploads/signature';
import { api, authHeader, registerUser } from './helpers';
import { createOffer, sampleOffer, setupActors } from './factories';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';

const PDF = Buffer.from('%PDF-1.4\n1 0 obj\n<<>>\nendobj\n%%EOF\n');
const UPLOAD_DIR = path.join(process.cwd(), '.cache', 'test-uploads');

interface SignedUpload {
  url: string;
  key: string;
  status: string;
  expiresAt: string;
}

async function signCv(token: string, overrides: Record<string, unknown> = {}): Promise<SignedUpload> {
  const response = await api()
    .post('/api/v1/uploads/cv/sign')
    .set('Authorization', authHeader(token))
    .send({
      fileName: 'cv.pdf',
      contentType: 'application/pdf',
      size: PDF.length,
      ...overrides,
    });

  expect(response.status).toBe(200);
  return response.body as SignedUpload;
}

function putCv(url: string, body: Buffer = PDF, contentType = 'application/pdf') {
  return api().put(url).set('Content-Type', contentType).send(body);
}

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(async () => {
  await disconnectTestMongo();
  await rm(UPLOAD_DIR, { recursive: true, force: true });
});

describe('signed CV uploads', () => {
  it('signs, uploads and downloads a PDF through the complete flow', async () => {
    const student = await registerUser();
    const signed = await signCv(student.accessToken);

    expect(signed.key).toMatch(/^[0-9a-f]{24}\/[0-9a-f-]{36}\.pdf$/i);
    expect(signed.status).toBe('pending');
    expect(signed.url).toMatch(
      /^\/api\/v1\/uploads\/cv\/[0-9a-f]{24}\/[0-9a-f-]{36}\.pdf\?expires=\d+&signature=[0-9a-f]{64}$/i,
    );

    const uploaded = await putCv(signed.url);
    expect(uploaded.status).toBe(200);
    expect(uploaded.body).toEqual({ key: signed.key, status: 'completed' });

    const stored = await readFile(path.join(UPLOAD_DIR, signed.key));
    expect(stored).toEqual(PDF);

    const downloaded = await api()
      .get(`/api/v1/uploads/cv/${signed.key}`)
      .set('Authorization', authHeader(student.accessToken));
    expect(downloaded.status).toBe(200);
    expect(downloaded.headers['content-type']).toContain('application/pdf');
    expect(downloaded.headers['content-disposition']).toBe(`inline; filename="${signed.key.split('/')[1]}"`);
    expect(Number(downloaded.headers['content-length'])).toBe(PDF.length);
  });

  it('rejects forged signatures, expired URLs, wrong MIME types, oversize bodies and reuse', async () => {
    const student = await registerUser();
    const signed = await signCv(student.accessToken);

    const forged = await putCv(signed.url.replace(/signature=[0-9a-f]{64}/i, `signature=${'0'.repeat(64)}`));
    expect(forged.status).toBe(403);
    expect(forged.body.error.code).toBe('FORBIDDEN');

    const secret = env.uploadSigningSecret;
    expect(secret).toBeTruthy();
    const expired = Math.floor(Date.now() / 1000) - 60;
    const expiredSignature = createUploadSignature(secret ?? '', signed.key, expired, 'application/pdf');
    const expiredUrl = `/api/v1/uploads/cv/${signed.key}?expires=${expired}&signature=${expiredSignature}`;
    const expiredResponse = await putCv(expiredUrl);
    expect(expiredResponse.status).toBe(403);

    const wrongMime = await putCv(signed.url, PDF, 'text/plain');
    expect(wrongMime.status).toBe(415);

    const tooLarge = await signCv(student.accessToken, { size: MAX_UPLOAD_BYTES });
    const oversize = await putCv(tooLarge.url, Buffer.alloc(MAX_UPLOAD_BYTES + 1, 1));
    expect(oversize.status).toBe(413);

    expect((await putCv(signed.url)).status).toBe(200);
    const reused = await putCv(signed.url);
    expect(reused.status).toBe(409);
    expect(reused.body.error.code).toBe('CONFLICT');
  });

  it('accepts cvKey on applications and authorizes PDF downloads by object', async () => {
    const actors = await setupActors('upload-auth');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const signed = await signCv(actors.student.accessToken);
    expect((await putCv(signed.url)).status).toBe(200);

    const created = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ offerId: offer.id, cvKey: signed.key });

    expect(created.status).toBe(201);
    expect(created.body.cvKey).toBe(signed.key);
    expect(created.body.cvUrl).toBe(`/api/v1/uploads/cv/${signed.key}`);

    const otherStudent = await registerUser({ email: 'other-student@upload-auth.test' });
    const cvPath = `/api/v1/uploads/cv/${signed.key}`;
    const owner = await api().get(cvPath).set('Authorization', authHeader(actors.student.accessToken));
    const recruiter = await api().get(cvPath).set('Authorization', authHeader(actors.recruiter.accessToken));
    const coordinator = await api().get(cvPath).set('Authorization', authHeader(actors.coordinator.accessToken));
    const otherRecruiter = await api().get(cvPath).set('Authorization', authHeader(actors.recruiterB.accessToken));
    const stranger = await api().get(cvPath).set('Authorization', authHeader(otherStudent.accessToken));
    const anonymous = await api().get(cvPath);

    expect(owner.status).toBe(200);
    expect(recruiter.status).toBe(200);
    expect(coordinator.status).toBe(200);
    expect(otherRecruiter.status).toBe(403);
    expect(stranger.status).toBe(403);
    expect(anonymous.status).toBe(401);
  });

  it('rejects pending or foreign uploads and invalid signing input', async () => {
    const actors = await setupActors('upload-app');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const student = actors.student;
    const pending = await signCv(student.accessToken);

    const pendingApplication = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(student.accessToken))
      .send({ offerId: offer.id, cvKey: pending.key });
    expect(pendingApplication.status).toBe(403);

    const otherStudent = await registerUser({ email: 'foreign-student@upload-app.test' });
    const foreign = await signCv(otherStudent.accessToken);
    expect((await putCv(foreign.url)).status).toBe(200);

    const foreignApplication = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(student.accessToken))
      .send({ offerId: offer.id, cvKey: foreign.key });
    expect(foreignApplication.status).toBe(403);

    const both = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(student.accessToken))
      .send({ offerId: offer.id, cvUrl: 'https://example.test/cv.pdf', cvKey: foreign.key });
    expect(both.status).toBe(422);

    const badMime = await api()
      .post('/api/v1/uploads/cv/sign')
      .set('Authorization', authHeader(student.accessToken))
      .send({ fileName: 'cv.pdf', contentType: 'image/png', size: PDF.length });
    expect(badMime.status).toBe(422);

    const badSize = await api()
      .post('/api/v1/uploads/cv/sign')
      .set('Authorization', authHeader(student.accessToken))
      .send({ fileName: 'cv.pdf', contentType: 'application/pdf', size: MAX_UPLOAD_BYTES + 1 });
    expect(badSize.status).toBe(422);
  });
});
