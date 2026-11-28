import { Router } from 'express';
import { requireAuth } from '../../shared/auth';
import { validate } from '../../shared/validate';
import { applicationIdParamsSchema } from '../applications/schema';
import * as controller from './interviews.controller';
import {
  createInterviewSchema,
  interviewIdParamsSchema,
  listInterviewsQuerySchema,
  updateInterviewSchema,
} from './schema';

export const applicationInterviewsRouter = Router({ mergeParams: true });

applicationInterviewsRouter.use(requireAuth());

applicationInterviewsRouter.get(
  '/',
  validate({ params: applicationIdParamsSchema, query: listInterviewsQuerySchema }),
  controller.listForApplication,
);
applicationInterviewsRouter.post(
  '/',
  requireAuth('recruiter'),
  validate({ params: applicationIdParamsSchema, body: createInterviewSchema }),
  controller.create,
);

export const interviewsRouter = Router();

interviewsRouter.use(requireAuth());

interviewsRouter.patch(
  '/:id',
  validate({ params: interviewIdParamsSchema, body: updateInterviewSchema }),
  controller.update,
);
