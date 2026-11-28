import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { api, authHeader, registerUser } from './helpers';
import { createApplication, createOffer, sampleOffer, setupActors } from './factories';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(disconnectTestMongo);

describe('applications', () => {
  it('creates an application with the student id from the token and rejects duplicates', async () => {
    const actors = await setupActors('apply-create');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);

    const created = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({
        offerId: offer.id,
        cvUrl: 'https://example.test/cv/student.pdf',
        studentId: actors.coordinator.user.id,
        role: 'coordinator',
      });

    expect(created.status).toBe(201);
    expect(created.body.studentId).toBe(actors.student.user.id);
    expect(created.body.companyId).toBe(actors.companyA.id);
    expect(created.body.offerTitle).toBe(sampleOffer.title);
    expect(created.body.companyName).toBe(actors.companyA.name);
    expect(created.body.studentFullName).toBe('Test User');
    expect(created.body.status).toBe('applied');
    expect(created.body).not.toHaveProperty('role');

    const duplicate = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ offerId: offer.id, cvUrl: 'https://example.test/cv/other.pdf' });

    expect(duplicate.status).toBe(409);
    expect(duplicate.body.error.code).toBe('CONFLICT');
  });

  it('rejects closed offers and non-student applicants', async () => {
    const actors = await setupActors('apply-closed');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);

    const closed = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'closed' });
    expect(closed.status).toBe(200);

    const application = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ offerId: offer.id, cvUrl: 'https://example.test/cv/student.pdf' });
    expect(application.status).toBe(422);

    const recruiterApplication = await api()
      .post('/api/v1/applications')
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ offerId: offer.id, cvUrl: 'https://example.test/cv/recruiter.pdf' });
    expect(recruiterApplication.status).toBe(403);

    const anonymous = await api()
      .post('/api/v1/applications')
      .send({ offerId: offer.id, cvUrl: 'https://example.test/cv/anonymous.pdf' });
    expect(anonymous.status).toBe(401);
  });

  it('paginates and filters own and company applications', async () => {
    const actors = await setupActors('apply-list');
    const offers = [];
    for (let index = 0; index < 3; index += 1) {
      offers.push(await createOffer(actors.recruiter.accessToken, { ...sampleOffer, title: `Stage ${index} backend` }));
    }

    for (const [index, offer] of offers.entries()) {
      const created = await createApplication(actors.student.accessToken, offer.id);
      if (index === 0) {
        await api()
          .patch(`/api/v1/applications/${created.id}/status`)
          .set('Authorization', authHeader(actors.recruiter.accessToken))
          .send({ status: 'reviewing' });
      }
    }

    const mine = await api()
      .get('/api/v1/applications/mine?page=1&limit=2')
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(mine.status).toBe(200);
    expect(mine.body.total).toBe(3);
    expect(mine.body.items).toHaveLength(2);

    const filtered = await api()
      .get('/api/v1/applications/mine?status=reviewing')
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(filtered.body.total).toBe(1);

    const company = await api()
      .get('/api/v1/applications/company?limit=1&status=applied')
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(company.status).toBe(200);
    expect(company.body.total).toBe(2);
    expect(company.body.items[0].companyId).toBe(actors.companyA.id);

    const studentCompany = await api()
      .get('/api/v1/applications/company')
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(studentCompany.status).toBe(403);

    const otherCompany = await api()
      .get('/api/v1/applications/company')
      .set('Authorization', authHeader(actors.recruiterB.accessToken));
    expect(otherCompany.body.total).toBe(0);
  });

  it('enforces object authorization on detail reads', async () => {
    const actors = await setupActors('apply-detail');
    const otherStudent = await registerUser({ email: 'other-student@apply-detail.test' });
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const application = await createApplication(actors.student.accessToken, offer.id);

    const owner = await api()
      .get(`/api/v1/applications/${application.id}`)
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(owner.status).toBe(200);

    const other = await api()
      .get(`/api/v1/applications/${application.id}`)
      .set('Authorization', authHeader(otherStudent.accessToken));
    expect(other.status).toBe(403);
    expect(other.body.error.code).toBe('FORBIDDEN');

    const recruiter = await api()
      .get(`/api/v1/applications/${application.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(recruiter.status).toBe(200);

    const otherRecruiter = await api()
      .get(`/api/v1/applications/${application.id}`)
      .set('Authorization', authHeader(actors.recruiterB.accessToken));
    expect(otherRecruiter.status).toBe(403);

    const coordinator = await api()
      .get(`/api/v1/applications/${application.id}`)
      .set('Authorization', authHeader(actors.coordinator.accessToken));
    expect(coordinator.status).toBe(200);
  });

  it('enforces status transitions, ownership and one accepted application per offer', async () => {
    const actors = await setupActors('apply-status');
    const otherStudent = await registerUser({ email: 'other-student@apply-status.test' });
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const first = await createApplication(actors.student.accessToken, offer.id);
    const second = await createApplication(otherStudent.accessToken, offer.id, {
      cvUrl: 'https://example.test/cv/other.pdf',
    });

    const invalid = await api()
      .patch(`/api/v1/applications/${first.id}/status`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'accepted' });
    expect(invalid.status).toBe(422);
    expect(invalid.body.error.code).toBe('VALIDATION_ERROR');

    const wrongRecruiter = await api()
      .patch(`/api/v1/applications/${first.id}/status`)
      .set('Authorization', authHeader(actors.recruiterB.accessToken))
      .send({ status: 'reviewing' });
    expect(wrongRecruiter.status).toBe(403);

    for (const id of [first.id, second.id]) {
      for (const status of ['reviewing', 'interview', 'offer']) {
        const response = await api()
          .patch(`/api/v1/applications/${id}/status`)
          .set('Authorization', authHeader(actors.recruiter.accessToken))
          .send({ status });
        expect(response.status).toBe(200);
      }
    }

    const accepted = await api()
      .patch(`/api/v1/applications/${first.id}/status`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'accepted' });
    expect(accepted.status).toBe(200);

    const secondAccepted = await api()
      .patch(`/api/v1/applications/${second.id}/status`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'accepted' });
    expect(secondAccepted.status).toBe(409);
  });
});
