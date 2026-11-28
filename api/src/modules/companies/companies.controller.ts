import type { RequestHandler } from 'express';
import { z } from 'zod';
import { asyncHandler } from '../../shared/asyncHandler';
import { currentUser } from '../../shared/auth';
import { readValidated } from '../../shared/validate';
import * as service from './companies.service';
import {
  companyIdParamsSchema,
  createCompanySchema,
  listCompaniesQuerySchema,
  updateCompanySchema,
} from './schema';

export const list: RequestHandler = asyncHandler(async (_req, res) => {
  const query = readValidated<z.infer<typeof listCompaniesQuerySchema>>(res, 'query');
  res.json(await service.listCompanies(query));
});

export const detail: RequestHandler = asyncHandler(async (_req, res) => {
  const params = readValidated<z.infer<typeof companyIdParamsSchema>>(res, 'params');
  res.json(await service.getCompany(params.id));
});

export const create: RequestHandler = asyncHandler(async (req, res) => {
  const input = readValidated<z.infer<typeof createCompanySchema>>(res, 'body');
  res.status(201).json(await service.createCompany(input, currentUser(req).id));
});

export const update: RequestHandler = asyncHandler(async (_req, res) => {
  const params = readValidated<z.infer<typeof companyIdParamsSchema>>(res, 'params');
  const input = readValidated<z.infer<typeof updateCompanySchema>>(res, 'body');
  res.json(await service.updateCompany(params.id, input));
});
