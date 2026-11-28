import type { RequestHandler } from 'express';
import { z } from 'zod';
import { asyncHandler } from '../../shared/asyncHandler';
import { currentUser } from '../../shared/auth';
import { readValidated } from '../../shared/validate';
import * as service from './applications.service';
import {
  applicationIdParamsSchema,
  createApplicationSchema,
  listApplicationsQuerySchema,
  updateApplicationStatusSchema,
} from './schema';

export const create: RequestHandler = asyncHandler(async (req, res) => {
  const input = readValidated<z.infer<typeof createApplicationSchema>>(res, 'body');
  res.status(201).json(await service.createApplication(input, currentUser(req)));
});

export const listMine: RequestHandler = asyncHandler(async (req, res) => {
  const query = readValidated<z.infer<typeof listApplicationsQuerySchema>>(res, 'query');
  res.json(await service.listMine(currentUser(req), query));
});

export const listCompany: RequestHandler = asyncHandler(async (req, res) => {
  const query = readValidated<z.infer<typeof listApplicationsQuerySchema>>(res, 'query');
  res.json(await service.listCompany(currentUser(req), query));
});

export const detail: RequestHandler = asyncHandler(async (req, res) => {
  const params = readValidated<z.infer<typeof applicationIdParamsSchema>>(res, 'params');
  res.json(await service.getApplication(params.id, currentUser(req)));
});

export const updateStatus: RequestHandler = asyncHandler(async (req, res) => {
  const params = readValidated<z.infer<typeof applicationIdParamsSchema>>(res, 'params');
  const body = readValidated<z.infer<typeof updateApplicationStatusSchema>>(res, 'body');
  res.json(await service.setStatus(params.id, body.status, currentUser(req)));
});
