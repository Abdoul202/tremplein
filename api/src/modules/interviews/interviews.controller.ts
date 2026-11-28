import type { RequestHandler } from 'express';
import { z } from 'zod';
import { asyncHandler } from '../../shared/asyncHandler';
import { currentUser } from '../../shared/auth';
import { readValidated } from '../../shared/validate';
import { applicationIdParamsSchema } from '../applications/schema';
import * as service from './interviews.service';
import {
  createInterviewSchema,
  interviewIdParamsSchema,
  listInterviewsQuerySchema,
  updateInterviewSchema,
} from './schema';

export const listForApplication: RequestHandler = asyncHandler(async (req, res) => {
  const params = readValidated<z.infer<typeof applicationIdParamsSchema>>(res, 'params');
  const query = readValidated<z.infer<typeof listInterviewsQuerySchema>>(res, 'query');
  res.json(await service.listForApplication(params.id, currentUser(req), query));
});

export const create: RequestHandler = asyncHandler(async (req, res) => {
  const params = readValidated<z.infer<typeof applicationIdParamsSchema>>(res, 'params');
  const input = readValidated<z.infer<typeof createInterviewSchema>>(res, 'body');
  res.status(201).json(await service.createInterview(params.id, input, currentUser(req)));
});

export const update: RequestHandler = asyncHandler(async (req, res) => {
  const params = readValidated<z.infer<typeof interviewIdParamsSchema>>(res, 'params');
  const body = readValidated<z.infer<typeof updateInterviewSchema>>(res, 'body');
  res.json(await service.updateInterview(params.id, body.status, currentUser(req)));
});
