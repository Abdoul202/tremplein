import { randomUUID } from 'node:crypto';
import { Types } from 'mongoose';
import { expect } from 'vitest';
import { UserModel } from '../src/modules/users/user.model';
import { api, authHeader, registerUser, type AuthResponse } from './helpers';

export interface CompanyRecord {
  id: string;
  name: string;
  city: string;
}

export interface OfferRecord {
  id: string;
  companyId: string;
  title: string;
  status: string;
}

export interface ApplicationRecord {
  id: string;
  offerId: string;
  companyId: string;
  studentId: string;
  status: string;
}

export interface OfferInput {
  title: string;
  field: string;
  city: string;
  durationMonths: number;
  description: string;
}

export async function setRole(
  userId: string,
  role: 'recruiter' | 'coordinator',
  companyId?: string,
): Promise<void> {
  await UserModel.updateOne(
    { _id: new Types.ObjectId(userId) },
    { $set: { role, ...(companyId ? { companyId: new Types.ObjectId(companyId) } : {}) } },
  ).exec();
}

export async function createCompany(token: string, name: string, city: string): Promise<CompanyRecord> {
  const response = await api()
    .post('/api/v1/companies')
    .set('Authorization', authHeader(token))
    .send({ name, city, description: 'Demo company' });

  expect(response.status).toBe(201);
  return response.body as CompanyRecord;
}

export async function createOffer(token: string, input: OfferInput): Promise<OfferRecord> {
  const response = await api()
    .post('/api/v1/offers')
    .set('Authorization', authHeader(token))
    .send(input);

  expect(response.status).toBe(201);
  return response.body as OfferRecord;
}

export async function createApplication(
  token: string,
  offerId: string,
  overrides: Partial<{ cvUrl: string; coverLetter: string }> = {},
): Promise<ApplicationRecord> {
  const response = await api()
    .post('/api/v1/applications')
    .set('Authorization', authHeader(token))
    .send({
      offerId,
      cvUrl: overrides.cvUrl ?? 'https://example.test/cv/student.pdf',
      coverLetter: overrides.coverLetter ?? 'Please consider my application',
    });

  expect(response.status).toBe(201);
  return response.body as ApplicationRecord;
}

export interface Actors {
  student: AuthResponse;
  recruiter: AuthResponse;
  recruiterB: AuthResponse;
  coordinator: AuthResponse;
  companyA: CompanyRecord;
  companyB: CompanyRecord;
}

export async function setupActors(prefix: string): Promise<Actors> {
  const tag = `${prefix}-${randomUUID().slice(0, 8)}`;
  const student = await registerUser({ email: `student-${tag}@test.local` });
  const recruiter = await registerUser({ email: `recruiter-${tag}@test.local` });
  const recruiterB = await registerUser({ email: `recruiter-b-${tag}@test.local` });
  const coordinator = await registerUser({ email: `coordinator-${tag}@test.local` });

  await setRole(recruiter.user.id, 'recruiter');
  await setRole(recruiterB.user.id, 'recruiter');
  await setRole(coordinator.user.id, 'coordinator');

  const companyA = await createCompany(coordinator.accessToken, `Company A ${tag}`, 'Paris');
  const companyB = await createCompany(coordinator.accessToken, `Company B ${tag}`, 'Lyon');

  await setRole(recruiter.user.id, 'recruiter', companyA.id);
  await setRole(recruiterB.user.id, 'recruiter', companyB.id);

  return { student, recruiter, recruiterB, coordinator, companyA, companyB };
}

export const sampleOffer: OfferInput = {
  title: 'Stage backend Node.js',
  field: 'Development',
  city: 'Paris',
  durationMonths: 6,
  description: 'Backend internship with the API team',
};
