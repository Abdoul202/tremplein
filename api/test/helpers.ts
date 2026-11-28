import { randomUUID } from 'node:crypto';
import express from 'express';
import request from 'supertest';
import { expect } from 'vitest';
import { createApp } from '../src/app';

export const app: express.Express = createApp();

export function api() {
  return request(app);
}

export interface AuthResponse {
  user: {
    id: string;
    email: string;
    fullName: string;
    role: string;
  };
  accessToken: string;
  refreshToken: string;
}

export interface RegisterOptions {
  email?: string;
  password?: string;
  fullName?: string;
}

export async function registerUser(options: RegisterOptions = {}): Promise<AuthResponse> {
  const response = await api()
    .post('/api/v1/auth/register')
    .send({
      email: options.email ?? `user-${randomUUID()}@test.local`,
      password: options.password ?? 'Test12345!',
      fullName: options.fullName ?? 'Test User',
    });

  expect(response.status).toBe(201);
  return response.body as AuthResponse;
}

export function authHeader(token: string): string {
  return `Bearer ${token}`;
}
