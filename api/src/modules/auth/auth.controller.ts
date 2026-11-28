import type { RequestHandler } from 'express';
import { z } from 'zod';
import { asyncHandler } from '../../shared/asyncHandler';
import { currentUser } from '../../shared/auth';
import { readValidated } from '../../shared/validate';
import * as authService from './auth.service';
import { loginSchema, logoutSchema, refreshSchema, registerSchema } from './schema';

export const register: RequestHandler = asyncHandler(async (_req, res) => {
  const input = readValidated<z.infer<typeof registerSchema>>(res, 'body');
  res.status(201).json(await authService.register(input));
});

export const login: RequestHandler = asyncHandler(async (_req, res) => {
  const input = readValidated<z.infer<typeof loginSchema>>(res, 'body');
  res.json(await authService.login(input));
});

export const refresh: RequestHandler = asyncHandler(async (_req, res) => {
  const input = readValidated<z.infer<typeof refreshSchema>>(res, 'body');
  res.json(await authService.refresh(input.refreshToken));
});

export const logout: RequestHandler = asyncHandler(async (req, res) => {
  const input = readValidated<z.infer<typeof logoutSchema>>(res, 'body');
  await authService.logout(currentUser(req).id, input.refreshToken);
  res.status(204).end();
});

export const me: RequestHandler = asyncHandler(async (req, res) => {
  res.json({ user: await authService.getMe(currentUser(req).id) });
});
