import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { api, authHeader, registerUser } from './helpers';
import { createApplication, createOffer, sampleOffer, setupActors } from './factories';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(disconnectTestMongo);

function futureDate(days = 1): string {
  return new Date(Date.now() + days * 24 * 60 * 60 * 1000).toISOString();
}

function interviewInput(scheduledAt = futureDate()) {
  return { scheduledAt, mode: 'remote', note: 'Technical screening' };
}

async function postInterview(token: string, applicationId: string, input = interviewInput()) {
  return api()
    .post(`/api/v1/applications/${applicationId}/interviews`)
    .set('Authorization', authHeader(token))
    .send(input);
}

describe('interviews', () => {
  it('schedules interviews only for the company recruiter with a future date', async () => {
    const actors = await setupActors('interview-create');
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const application = await createApplication(actors.student.accessToken, offer.id);

    const studentAttempt = await postInterview(actors.student.accessToken, application.id);
    expect(studentAttempt.status).toBe(403);

    const otherRecruiter = await postInterview(actors.recruiterB.accessToken, application.id);
    expect(otherRecruiter.status).toBe(403);

    const past = await postInterview(actors.recruiter.accessToken, application.id, interviewInput(futureDate(-2)));
    expect(past.status).toBe(422);
    expect(past.body.error.code).toBe('VALIDATION_ERROR');

    const created = await postInterview(actors.recruiter.accessToken, application.id);
    expect(created.status).toBe(201);
    expect(created.body.status).toBe('proposed');
    expect(created.body.applicationId).toBe(application.id);

    const duplicate = await postInterview(actors.recruiter.accessToken, application.id);
    expect(duplicate.status).toBe(409);

    const applicationDetail = await api()
      .get(`/api/v1/applications/${application.id}`)
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(applicationDetail.body.status).toBe('interview');
  });

  it('lists interviews with the same object authorization and pagination', async () => {
    const actors = await setupActors('interview-list');
    const otherStudent = await registerUser({ email: 'other-student@interview-list.test' });
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const application = await createApplication(actors.student.accessToken, offer.id);

    await postInterview(actors.recruiter.accessToken, application.id);
    const first = await api()
      .get(`/api/v1/applications/${application.id}/interviews`)
      .set('Authorization', authHeader(actors.student.accessToken));
    expect(first.status).toBe(200);
    const interviewId = first.body.items[0].id as string;

    await api()
      .patch(`/api/v1/interviews/${interviewId}`)
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ status: 'confirmed' });

    await postInterview(actors.recruiter.accessToken, application.id, interviewInput(futureDate(3)));

    const paginated = await api()
      .get(`/api/v1/applications/${application.id}/interviews?page=1&limit=1`)
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(paginated.status).toBe(200);
    expect(paginated.body.total).toBe(2);
    expect(paginated.body.items).toHaveLength(1);

    const other = await api()
      .get(`/api/v1/applications/${application.id}/interviews`)
      .set('Authorization', authHeader(otherStudent.accessToken));
    expect(other.status).toBe(403);

    const otherRecruiter = await api()
      .get(`/api/v1/applications/${application.id}/interviews`)
      .set('Authorization', authHeader(actors.recruiterB.accessToken));
    expect(otherRecruiter.status).toBe(403);

    const coordinator = await api()
      .get(`/api/v1/applications/${application.id}/interviews`)
      .set('Authorization', authHeader(actors.coordinator.accessToken));
    expect(coordinator.status).toBe(200);
  });

  it('enforces role-specific transitions and syncs the application status', async () => {
    const actors = await setupActors('interview-status');
    const otherStudent = await registerUser({ email: 'other-student@interview-status.test' });
    const offer = await createOffer(actors.recruiter.accessToken, sampleOffer);
    const application = await createApplication(actors.student.accessToken, offer.id);

    const created = await postInterview(actors.recruiter.accessToken, application.id);
    const interviewId = created.body.id as string;

    const recruiterConfirm = await api()
      .patch(`/api/v1/interviews/${interviewId}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'confirmed' });
    expect(recruiterConfirm.status).toBe(403);

    const wrongStudent = await api()
      .patch(`/api/v1/interviews/${interviewId}`)
      .set('Authorization', authHeader(otherStudent.accessToken))
      .send({ status: 'confirmed' });
    expect(wrongStudent.status).toBe(403);

    const studentCancel = await api()
      .patch(`/api/v1/interviews/${interviewId}`)
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ status: 'cancelled' });
    expect(studentCancel.status).toBe(403);

    const confirmed = await api()
      .patch(`/api/v1/interviews/${interviewId}`)
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ status: 'confirmed' });
    expect(confirmed.status).toBe(200);
    expect(confirmed.body.status).toBe('confirmed');

    const invalidRepeat = await api()
      .patch(`/api/v1/interviews/${interviewId}`)
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ status: 'declined' });
    expect(invalidRepeat.status).toBe(422);

    const cancelled = await api()
      .patch(`/api/v1/interviews/${interviewId}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken))
      .send({ status: 'cancelled' });
    expect(cancelled.status).toBe(200);
    expect(cancelled.body.status).toBe('cancelled');

    const applicationDetail = await api()
      .get(`/api/v1/applications/${application.id}`)
      .set('Authorization', authHeader(actors.recruiter.accessToken));
    expect(applicationDetail.body.status).toBe('reviewing');

    const second = await postInterview(actors.recruiter.accessToken, application.id, interviewInput(futureDate(4)));
    const declined = await api()
      .patch(`/api/v1/interviews/${second.body.id}`)
      .set('Authorization', authHeader(actors.student.accessToken))
      .send({ status: 'declined' });
    expect(declined.status).toBe(200);
    expect(declined.body.status).toBe('declined');
  });
});
