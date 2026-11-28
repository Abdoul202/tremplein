import { Types } from 'mongoose';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { api, authHeader, registerUser, type AuthResponse } from './helpers';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';
import { UserModel } from '../src/modules/users/user.model';

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(disconnectTestMongo);

interface CompanyRecord {
  id: string;
  name: string;
  city: string;
}

interface OfferRecord {
  id: string;
  companyId: string;
  title: string;
}

async function promote(userId: string, role: 'recruiter' | 'coordinator', companyId?: string): Promise<void> {
  await UserModel.updateOne(
    { _id: new Types.ObjectId(userId) },
    {
      $set: {
        role,
        ...(companyId ? { companyId: new Types.ObjectId(companyId) } : {}),
      },
    },
  ).exec();
}

async function createCompany(token: string, name: string, city: string): Promise<CompanyRecord> {
  const response = await api()
    .post('/api/v1/companies')
    .set('Authorization', authHeader(token))
    .send({ name, city, description: 'Demo company' });

  expect(response.status).toBe(201);
  return response.body as CompanyRecord;
}

async function createOffer(
  token: string,
  input: {
    title: string;
    field: string;
    city: string;
    durationMonths: number;
    description: string;
    companyId?: string;
  },
): Promise<OfferRecord> {
  const response = await api()
    .post('/api/v1/offers')
    .set('Authorization', authHeader(token))
    .send(input);

  expect(response.status).toBe(201);
  return response.body as OfferRecord;
}

async function setupActors() {
  const student = await registerUser({ email: 'student@test.local' });
  const recruiter = await registerUser({ email: 'recruiter@test.local' });
  const recruiterB = await registerUser({ email: 'recruiter-b@test.local' });
  const coordinator = await registerUser({ email: 'coordinator@test.local' });

  await promote(recruiter.user.id, 'recruiter');
  await promote(recruiterB.user.id, 'recruiter');
  await promote(coordinator.user.id, 'coordinator');

  const companyA = await createCompany(coordinator.accessToken, 'Company A', 'Paris');
  const companyB = await createCompany(coordinator.accessToken, 'Company B', 'Lyon');
  await promote(recruiter.user.id, 'recruiter', companyA.id);
  await promote(recruiterB.user.id, 'recruiter', companyB.id);

  return { student, recruiter, recruiterB, coordinator, companyA, companyB };
}

async function createDemoOffers(recruiter: AuthResponse, otherCompanyId: string): Promise<OfferRecord[]> {
  const inputs = [
    {
      title: 'Stage backend Node.js',
      field: 'Development',
      city: 'Paris',
      durationMonths: 6,
      description: 'Backend internship with the API team',
      companyId: otherCompanyId,
    },
    {
      title: 'Stage mobile Flutter',
      field: 'Mobile',
      city: 'Lyon',
      durationMonths: 4,
      description: 'Mobile application internship',
    },
    {
      title: 'Alternance data analyst',
      field: 'Data',
      city: 'Paris',
      durationMonths: 12,
      description: 'Data analysis alternation',
    },
  ];

  const offers: OfferRecord[] = [];
  for (const input of inputs) {
    offers.push(await createOffer(recruiter.accessToken, input));
  }
  return offers;
}

describe('companies', () => {
  it('lists companies with pagination and a city filter, and returns a detail', async () => {
    const { student, companyB } = await setupActors();
    const token = authHeader(student.accessToken);

    const list = await api().get('/api/v1/companies?page=1&limit=1').set('Authorization', token);
    expect(list.status).toBe(200);
    expect(list.body.total).toBe(2);
    expect(list.body.page).toBe(1);
    expect(list.body.limit).toBe(1);
    expect(list.body.items).toHaveLength(1);

    const filtered = await api().get('/api/v1/companies?city=Lyon').set('Authorization', token);
    expect(filtered.status).toBe(200);
    expect(filtered.body.total).toBe(1);
    expect(filtered.body.items[0].id).toBe(companyB.id);

    const detail = await api().get(`/api/v1/companies/${companyB.id}`).set('Authorization', token);
    expect(detail.status).toBe(200);
    expect(detail.body.name).toBe('Company B');

    const missing = await api()
      .get('/api/v1/companies/000000000000000000000000')
      .set('Authorization', token);
    expect(missing.status).toBe(404);
    expect(missing.body.error.code).toBe('NOT_FOUND');
  });

  it('requires authentication and the coordinator role for creation', async () => {
    const { student, recruiter } = await setupActors();

    const anonymous = await api().get('/api/v1/companies');
    expect(anonymous.status).toBe(401);

    const studentCreate = await api()
      .post('/api/v1/companies')
      .set('Authorization', authHeader(student.accessToken))
      .send({ name: 'Forbidden Company', city: 'Paris' });
    expect(studentCreate.status).toBe(403);
    expect(studentCreate.body.error.code).toBe('FORBIDDEN');

    const recruiterCreate = await api()
      .post('/api/v1/companies')
      .set('Authorization', authHeader(recruiter.accessToken))
      .send({ name: 'Forbidden Company', city: 'Paris' });
    expect(recruiterCreate.status).toBe(403);
  });
});

describe('offers', () => {
  it('supports pagination, filters, search, sorting and detail', async () => {
    const { student, recruiter, recruiterB, companyA } = await setupActors();
    await createDemoOffers(recruiter, companyA.id);
    const token = authHeader(student.accessToken);

    const firstPage = await api().get('/api/v1/offers?page=1&limit=2').set('Authorization', token);
    expect(firstPage.status).toBe(200);
    expect(firstPage.body.total).toBe(3);
    expect(firstPage.body.page).toBe(1);
    expect(firstPage.body.limit).toBe(2);
    expect(firstPage.body.items).toHaveLength(2);

    const secondPage = await api().get('/api/v1/offers?page=2&limit=2').set('Authorization', token);
    expect(secondPage.status).toBe(200);
    expect(secondPage.body.items).toHaveLength(1);

    const byCity = await api().get('/api/v1/offers?city=Paris').set('Authorization', token);
    expect(byCity.body.total).toBe(2);

    const byField = await api().get('/api/v1/offers?field=Mobile').set('Authorization', token);
    expect(byField.body.total).toBe(1);

    const byDuration = await api().get('/api/v1/offers?durationMonths=12').set('Authorization', token);
    expect(byDuration.status).toBe(200);
    expect(byDuration.body.total).toBe(1);
    expect(byDuration.body.items[0].title).toBe('Alternance data analyst');

    const byMine = await api().get('/api/v1/offers?mine=1').set('Authorization', authHeader(recruiter.accessToken));
    expect(byMine.status).toBe(200);
    expect(byMine.body.total).toBe(3);

    const mineOtherCompany = await api()
      .get('/api/v1/offers?mine=1')
      .set('Authorization', authHeader(recruiterB.accessToken));
    expect(mineOtherCompany.status).toBe(200);
    expect(mineOtherCompany.body.total).toBe(0);

    const byStatus = await api().get('/api/v1/offers?status=closed').set('Authorization', token);
    expect(byStatus.body.total).toBe(0);

    const bySearch = await api().get('/api/v1/offers?q=backend').set('Authorization', token);
    expect(bySearch.body.total).toBe(1);
    expect(bySearch.body.items[0].title).toBe('Stage backend Node.js');

    const sorted = await api().get('/api/v1/offers?sort=oldest').set('Authorization', token);
    expect(sorted.status).toBe(200);
    expect(sorted.body.items).toHaveLength(3);

    const tooLarge = await api().get('/api/v1/offers?limit=51').set('Authorization', token);
    expect(tooLarge.status).toBe(422);
    expect(tooLarge.body.error.code).toBe('VALIDATION_ERROR');

    const detail = await api().get(`/api/v1/offers/${bySearch.body.items[0].id}`).set('Authorization', token);
    expect(detail.status).toBe(200);
    expect(detail.body.title).toBe('Stage backend Node.js');

    const missing = await api()
      .get('/api/v1/offers/000000000000000000000000')
      .set('Authorization', token);
    expect(missing.status).toBe(404);

    const invalid = await api().get('/api/v1/offers/not-an-id').set('Authorization', token);
    expect(invalid.status).toBe(422);
  });

  it('requires a token for reading and a recruiter or coordinator role for creation', async () => {
    const { student, recruiter, coordinator, companyA, companyB } = await setupActors();

    const anonymous = await api().get('/api/v1/offers');
    expect(anonymous.status).toBe(401);
    expect(anonymous.body.error.code).toBe('UNAUTHORIZED');

    const input = {
      title: 'Stage sécurité',
      field: 'Security',
      city: 'Paris',
      durationMonths: 6,
      description: 'Security internship with the platform team',
    };

    const studentCreate = await api()
      .post('/api/v1/offers')
      .set('Authorization', authHeader(student.accessToken))
      .send(input);
    expect(studentCreate.status).toBe(403);

    const recruiterOffer = await createOffer(recruiter.accessToken, { ...input, companyId: companyB.id });
    expect(recruiterOffer.companyId).toBe(companyA.id);

    const coordinatorOffer = await createOffer(coordinator.accessToken, { ...input, companyId: companyB.id });
    expect(coordinatorOffer.companyId).toBe(companyB.id);

    const invalid = await api()
      .post('/api/v1/offers')
      .set('Authorization', authHeader(coordinator.accessToken))
      .send({ ...input, companyId: 'invalid' });
    expect(invalid.status).toBe(422);
  });
});
