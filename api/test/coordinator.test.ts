import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { api, authHeader, registerUser } from './helpers';
import { createApplication, createOffer, sampleOffer, setupActors } from './factories';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(disconnectTestMongo);

describe('coordinator placements', () => {
  it('aggregates applications by company and status with filters and pagination', async () => {
    const actors = await setupActors('placements');
    const otherStudent = await registerUser({ email: 'other-student@placements.test' });

    const offerA = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const offerB = await createOffer(actors.recruiterB.accessToken, {
      ...sampleOffer,
      title: 'StageData',
    });

    const first = await createApplication(actors.student.accessToken, offerA.id);
    await createApplication(otherStudent.accessToken, offerA.id);
    await createApplication(actors.student.accessToken, offerB.id);

    await api()
      .patch(`/api/v1/applications/${first.id}/status`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'reviewing' });

    const placements = await api()
      .get('/api/v1/coordinator/placements')
      .set('Authorization', authHeader(actors.coordinator.accessToken));
    expect(placements.status).toBe(200);
    expect(placements.body.total).toBe(3);
    expect(placements.body.items).toHaveLength(3);
    expect(placements.body.items[0]).toHaveProperty('companyName');
    expect(placements.body.items[0]).toHaveProperty('count');

    const byStatus = await api()
      .get('/api/v1/coordinator/placements?status=applied')
      .set('Authorization', authHeader(actors.coordinator.accessToken));
    expect(byStatus.body.total).toBe(2);

    const byCompany = await api()
      .get(`/api/v1/coordinator/placements?companyId=${actors.companyA.id}`)
      .set('Authorization', authHeader(actors.coordinator.accessToken));
    expect(byCompany.body.total).toBe(2);
    expect(byCompany.body.items.every((item: { companyId: string }) => item.companyId === actors.companyA.id)).toBe(
      true,
    );

    const paginated = await api()
      .get('/api/v1/coordinator/placements?page=1&limit=1')
      .set('Authorization', authHeader(actors.coordinator.accessToken));
    expect(paginated.body.total).toBe(3);
    expect(paginated.body.items).toHaveLength(1);
  });

  it('requires the coordinator role', async () => {
    const actors = await setupActors('placements-auth');

    const anonymous = await api().get('/api/v1/coordinator/placements');
    expect(anonymous.status).toBe(401);

    const student = await api()
      .get('/api/v1/coordinator/placements')
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(student.status).toBe(403);

    const recruiter = await api()
      .get('/api/v1/coordinator/placements')
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(recruiter.status).toBe(403);
  });
});
