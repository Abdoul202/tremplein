import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { api, authHeader } from './helpers';
import { createApplication, createOffer, sampleOffer, setupActors } from './factories';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(disconnectTestMongo);

describe('offer and company updates', () => {
  it('protects offer updates by ownership and role', async () => {
    const actors = await setupActors('offer-update');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);

    const student = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ title: 'Forbidden update' });
    expect(student.status).toBe(403);

    const otherRecruiter = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.recruiterB.accessToken))
      .send({ title: 'Forbidden update' });
    expect(otherRecruiter.status).toBe(403);
    expect(otherRecruiter.body.error.code).toBe('FORBIDDEN');

    const owner = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ title: 'Stage backend TypeScript', durationMonths: 9 });
    expect(owner.status).toBe(200);
    expect(owner.body.title).toBe('Stage backend TypeScript');
    expect(owner.body.durationMonths).toBe(9);

    const invalid = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.coordinator.accessToken))
      .send({ durationMonths: 99 });
    expect(invalid.status).toBe(422);
  });

  it('blocks deletion when applications exist and allows deletion otherwise', async () => {
    const actors = await setupActors('offer-delete');
    const withApplication = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const emptyOffer = await createOffer(actors.recruiter.accessToken, {
      ...sampleOffer,
      title: 'Stage sans candidatures',
    });

    await createApplication(actors.student.accessToken, withApplication.id);

    const conflict = await api()
      .delete(`/api/v1/offers/${withApplication.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(conflict.status).toBe(409);

    const otherRecruiter = await api()
      .delete(`/api/v1/offers/${emptyOffer.id}`)
      .set('Authorization', authHeader(actors.recruiterB.accessToken));
    expect(otherRecruiter.status).toBe(403);

    const deleted = await api()
      .delete(`/api/v1/offers/${emptyOffer.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(deleted.status).toBe(204);

    const detail = await api()
      .get(`/api/v1/offers/${emptyOffer.id}`)
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(detail.status).toBe(404);
  });

  it('validates offers only for coordinators and once', async () => {
    const actors = await setupActors('offer-validate');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    expect(offer.status).toBe('published');

    const recruiter = await api()
      .post(`/api/v1/offers/${offer.id}/validate`)
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(recruiter.status).toBe(403);

    const validated = await api()
      .post(`/api/v1/offers/${offer.id}/validate`)
      .set('Authorization', authHeader(actors.coordinator.accessToken));
    expect(validated.status).toBe(200);
    expect(validated.body.status).toBe('validated');

    const repeated = await api()
      .post(`/api/v1/offers/${offer.id}/validate`)
      .set('Authorization', authHeader(actors.coordinator.accessToken));
    expect(repeated.status).toBe(409);
  });

  it('lets recruiters only close their offers while coordinators manage any status', async () => {
    const actors = await setupActors('offer-status-gate');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);

    const selfValidate = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'validated' });
    expect(selfValidate.status).toBe(403);
    expect(selfValidate.body.error.code).toBe('FORBIDDEN');

    const republish = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'published' });
    expect(republish.status).toBe(403);

    const closed = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'closed' });
    expect(closed.status).toBe(200);
    expect(closed.body.status).toBe('closed');

    const reopen = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'published' });
    expect(reopen.status).toBe(403);

    const coordinatorReopen = await api()
      .patch(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.coordinator.accessToken))
      .send({ status: 'published' });
    expect(coordinatorReopen.status).toBe(200);
    expect(coordinatorReopen.body.status).toBe('published');
  });

  it('updates companies only for coordinators and refreshes offer company names', async () => {
    const actors = await setupActors('company-update');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);

    const recruiter = await api()
      .patch(`/api/v1/companies/${actors.companyA.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ city: 'Nice' });
    expect(recruiter.status).toBe(403);

    const coordinator = await api()
      .patch(`/api/v1/companies/${actors.companyA.id}`)
      .set('Authorization', authHeader(actors.coordinator.accessToken))
      .send({ name: 'Company A Renamed', city: 'Nice' });
    expect(coordinator.status).toBe(200);
    expect(coordinator.body.name).toBe('Company A Renamed');

    const offerDetail = await api()
      .get(`/api/v1/offers/${offer.id}`)
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(offerDetail.body.companyName).toBe('Company A Renamed');
  });
});
