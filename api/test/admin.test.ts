import request from 'supertest';
import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { app } from './helpers';
import { registerUser } from './helpers';
import { createOffer, sampleOffer, setRole } from './factories';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';
import { UserModel } from '../src/modules/users/user.model';

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(disconnectTestMongo);

function extractCsrf(html: string): string {
  const match = html.match(/name="_csrf" value="([0-9a-f]+)"/);
  expect(match).not.toBeNull();
  return match?.[1] ?? '';
}

function extractCompanyId(html: string): string {
  const match = html.match(/action="\/admin\/companies\/([0-9a-f]{24})\/attach"/);
  expect(match).not.toBeNull();
  return match?.[1] ?? '';
}

async function loginCoordinator(email: string): Promise<request.Agent> {
  const agent = request.agent(app);
  const loginPage = await agent.get('/admin/login');
  const csrf = extractCsrf(loginPage.text);

  const login = await agent
    .post('/admin/login')
    .type('form')
    .send({ email, password: 'Test12345!', _csrf: csrf });

  expect(login.status).toBe(302);
  expect(login.headers.location).toBe('/admin');
  return agent;
}

describe('admin console', () => {
  it('redirects anonymous visitors to the login page and rejects non-coordinator logins', async () => {
    const anonymous = await request(app).get('/admin').redirects(0);
    expect(anonymous.status).toBe(302);
    expect(anonymous.headers.location).toBe('/admin/login');

    const loginPage = await request(app).get('/admin/login');
    expect(loginPage.status).toBe(200);
    expect(loginPage.text).toContain('Console coordinateur');

    const student = await registerUser();
    const attemptAgent = request.agent(app);
    const attemptPage = await attemptAgent.get('/admin/login');
    const csrf = extractCsrf(attemptPage.text);
    const rejected = await attemptAgent
      .post('/admin/login')
      .type('form')
      .send({ email: student.user.email, password: 'Test12345!', _csrf: csrf });

    expect(rejected.status).toBe(401);
    expect(rejected.text).toContain('Identifiants invalides');
  });

  it('logs the coordinator in, shows pages and validates an offer through its form', async () => {
    const coordinator = await registerUser({ email: 'admin-coord@test.local' });
    await setRole(coordinator.user.id, 'coordinator');
    const company = await request(app)
      .post('/api/v1/companies')
      .set('Authorization', `Bearer ${coordinator.accessToken}`)
      .send({ name: 'Admin Co', city: 'Paris' });
    expect(company.status).toBe(201);
    const recruiter = await registerUser({ email: 'admin-rec@test.local' });
    await setRole(recruiter.user.id, 'recruiter', company.body.id);
    const offer = await createOffer(recruiter.accessToken, sampleOffer);

    const agent = await loginCoordinator('admin-coord@test.local');

    const dashboard = await agent.get('/admin');
    expect(dashboard.status).toBe(200);
    expect(dashboard.text).toContain('Tableau de bord');
    expect(dashboard.text).toContain('Offres par statut');

    const noCsrf = await agent.post(`/admin/offers/${offer.id}/validate`).type('form').send({});
    expect(noCsrf.status).toBe(302);
    expect(noCsrf.headers.location).toContain('error=');

    const offersPage = await agent.get('/admin/offers');
    expect(offersPage.status).toBe(200);
    expect(offersPage.text).toContain(sampleOffer.title);
    const csrf = extractCsrf(offersPage.text);

    const validate = await agent
      .post(`/admin/offers/${offer.id}/validate`)
      .type('form')
      .send({ _csrf: csrf });
    expect(validate.status).toBe(302);
    expect(validate.headers.location).toContain('ok=');

    const detail = await request(app)
      .get(`/api/v1/offers/${offer.id}`)
      .set('Authorization', `Bearer ${recruiter.accessToken}`);
    expect(detail.body.status).toBe('validated');
  });

  it('creates companies and attaches self-registered recruiters to them', async () => {
    const coordinator = await registerUser({ email: 'attach-coord@test.local' });
    await setRole(coordinator.user.id, 'coordinator');
    const recruiter = await registerUser({ email: 'attach-rec@test.local', fullName: 'Attachable Recruiter' });
    await setRole(recruiter.user.id, 'recruiter');

    const agent = await loginCoordinator('attach-coord@test.local');
    const companiesPage = await agent.get('/admin/companies');
    const csrf = extractCsrf(companiesPage.text);

    const create = await agent
      .post('/admin/companies/create')
      .type('form')
      .send({ name: 'Attach Co', city: 'Paris', _csrf: csrf });
    expect(create.status).toBe(302);
    expect(create.headers.location).toContain('ok=');

    const refreshed = await agent.get('/admin/companies');
    const companyId = extractCompanyId(refreshed.text);

    const attach = await agent
      .post(`/admin/companies/${companyId}/attach`)
      .type('form')
      .send({ email: 'attach-rec@test.local', _csrf: csrf });
    expect(attach.status).toBe(302);
    expect(attach.headers.location).toContain('ok=');

    const attached = await UserModel.findById(recruiter.user.id).lean().exec();
    expect(String(attached?.companyId) === companyId).toBe(true);

    const company = await request(app)
      .get(`/api/v1/companies/${companyId}`)
      .set('Authorization', `Bearer ${recruiter.accessToken}`);
    expect(company.status).toBe(200);
    expect(company.body.recruiterIds).toContain(recruiter.user.id);

    const offer = await request(app)
      .post('/api/v1/offers')
      .set('Authorization', `Bearer ${recruiter.accessToken}`)
      .send({ ...sampleOffer, title: 'Stage via console' });
    expect(offer.status).toBe(201);
  });

  it('rejects actions with a wrong CSRF token', async () => {
    const coordinator = await registerUser({ email: 'csrf-coord@test.local' });
    await setRole(coordinator.user.id, 'coordinator');
    const agent = await loginCoordinator('csrf-coord@test.local');

    const bad = await agent.post('/admin/companies/create').type('form').send({ name: 'Nope', _csrf: 'f'.repeat(32) });
    expect(bad.status).toBe(302);
    expect(bad.headers.location).toContain('error=');
  });
});
