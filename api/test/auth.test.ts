import { afterAll, afterEach, beforeAll, describe, expect, it } from 'vitest';
import { api, authHeader, registerUser } from './helpers';
import { clearTestMongo, connectTestMongo, disconnectTestMongo } from './mongo';

beforeAll(connectTestMongo);
afterEach(clearTestMongo);
afterAll(disconnectTestMongo);

describe('auth', () => {
  it('registers a student and strips unknown fields', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({
        email: 'student@test.local',
        password: 'Test12345!',
        fullName: 'Test Student',
        role: 'coordinator',
        isAdmin: true,
      });

    expect(response.status).toBe(201);
    expect(response.body.user.role).toBe('student');
    expect(response.body.user.email).toBe('student@test.local');
    expect(response.body.user).not.toHaveProperty('passwordHash');
    expect(response.body.user).not.toHaveProperty('isAdmin');
    expect(response.body.accessToken).toBeTypeOf('string');
    expect(response.body.refreshToken).toBeTypeOf('string');
  });

  it('rejects a duplicate email with 409', async () => {
    await registerUser({ email: 'duplicate@test.local' });
    const response = await api()
      .post('/api/v1/auth/register')
      .send({ email: 'duplicate@test.local', password: 'Test12345!', fullName: 'Other User' });

    expect(response.status).toBe(409);
    expect(response.body.error.code).toBe('CONFLICT');
    expect(response.body.error).not.toHaveProperty('details');
  });

  it('rejects invalid registration input with 422', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({ email: 'not-an-email', password: 'short', fullName: 'A' });

    expect(response.status).toBe(422);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(response.body.error.details.fieldErrors).toHaveProperty('password');
  });

  it('logs in with a password and rejects a wrong password', async () => {
    const registered = await registerUser({ email: 'login@test.local', password: 'Test12345!' });

    const login = await api()
      .post('/api/v1/auth/login')
      .send({ email: 'login@test.local', password: 'Test12345!' });

    expect(login.status).toBe(200);
    expect(login.body.user.id).toBe(registered.user.id);
    expect(login.body.accessToken).toBeTypeOf('string');

    const wrong = await api()
      .post('/api/v1/auth/login')
      .send({ email: 'login@test.local', password: 'Wrong12345!' });

    expect(wrong.status).toBe(401);
    expect(wrong.body.error.code).toBe('UNAUTHORIZED');
  });

  it('rotates refresh tokens, rejects reuse and revokes the session on logout', async () => {
    const registered = await registerUser({ email: 'refresh@test.local' });

    const first = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: registered.refreshToken });

    expect(first.status).toBe(200);
    expect(first.body.refreshToken).not.toBe(registered.refreshToken);

    const reuse = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: registered.refreshToken });

    expect(reuse.status).toBe(401);
    expect(reuse.body.error.code).toBe('UNAUTHORIZED');

    const second = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: first.body.refreshToken });

    expect(second.status).toBe(200);

    const logout = await api()
      .post('/api/v1/auth/logout')
      .set('Authorization', authHeader(second.body.accessToken))
      .send({ refreshToken: second.body.refreshToken });

    expect(logout.status).toBe(204);

    const afterLogout = await api()
      .post('/api/v1/auth/refresh')
      .send({ refreshToken: second.body.refreshToken });

    expect(afterLogout.status).toBe(401);
  });

  it('registers a recruiter with their own company', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({
        email: 'recruiter-self@test.local',
        password: 'Test12345!',
        fullName: 'Self Recruiter',
        accountType: 'recruiter',
        companyName: 'Self Company',
      });

    expect(response.status).toBe(201);
    expect(response.body.user.role).toBe('recruiter');
    expect(response.body.user.companyId).toBeTypeOf('string');

    const companies = await api()
      .get('/api/v1/companies')
      .set('Authorization', authHeader(response.body.accessToken));
    expect(companies.status).toBe(200);
    expect(companies.body.total).toBe(1);
    expect(companies.body.items[0].name).toBe('Self Company');
    expect(companies.body.items[0].recruiterIds).toContain(response.body.user.id);

    const offer = await api()
      .post('/api/v1/offers')
      .set('Authorization', authHeader(response.body.accessToken))
      .send({
        title: 'Stage recruteur autonome',
        field: 'Development',
        city: 'Paris',
        durationMonths: 6,
        description: 'Offer created right after self-registration',
      });
    expect(offer.status).toBe(201);
    expect(offer.body.companyId).toBe(response.body.user.companyId);
  });

  it('rejects recruiter registration without a company name with 422', async () => {
    const response = await api()
      .post('/api/v1/auth/register')
      .send({
        email: 'recruiter-nocompany@test.local',
        password: 'Test12345!',
        fullName: 'No Company Recruiter',
        accountType: 'recruiter',
      });

    expect(response.status).toBe(422);
    expect(response.body.error.code).toBe('VALIDATION_ERROR');
    expect(response.body.error.details.fieldErrors).toHaveProperty('companyName');
  });

  it('rejects recruiter registration for an existing company name with 409', async () => {
    // The existing company is created by a first recruiter registration; the coordinator
    // attach flow is exercised in the admin console tests.
    const first = await api()
      .post('/api/v1/auth/register')
      .send({
        email: 'first-recruiter@test.local',
        password: 'Test12345!',
        fullName: 'First Recruiter',
        accountType: 'recruiter',
        companyName: 'Existing Company',
      });
    expect(first.status).toBe(201);

    const second = await api()
      .post('/api/v1/auth/register')
      .send({
        email: 'second-recruiter@test.local',
        password: 'Test12345!',
        fullName: 'Second Recruiter',
        accountType: 'recruiter',
        companyName: 'existing company',
      });

    expect(second.status).toBe(409);
    expect(second.body.error.code).toBe('CONFLICT');
  });

  it('protects /me and returns the current user with an access token', async () => {
    const registered = await registerUser({ email: 'me@test.local', fullName: 'Me User' });

    const anonymous = await api().get('/api/v1/auth/me');
    expect(anonymous.status).toBe(401);
    expect(anonymous.body.error.code).toBe('UNAUTHORIZED');

    const me = await api()
      .get('/api/v1/auth/me')
      .set('Authorization', authHeader(registered.accessToken));

    expect(me.status).toBe(200);
    expect(me.body.user.id).toBe(registered.user.id);
    expect(me.body.user.fullName).toBe('Me User');
  });
});
