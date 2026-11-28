import { Router } from 'express';
import { requireAuth } from '../../shared/auth';
import { validate } from '../../shared/validate';
import * as controller from './coordinator.controller';
import { placementsQuerySchema } from './schema';

export const coordinatorRouter = Router();

coordinatorRouter.get(
  '/placements',
  requireAuth('coordinator'),
  validate({ query: placementsQuerySchema }),
  controller.placements,
);
