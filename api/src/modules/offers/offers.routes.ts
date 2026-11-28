import { Router } from 'express';
import { requireAuth } from '../../shared/auth';
import { validate } from '../../shared/validate';
import * as controller from './offers.controller';
import { createOfferSchema, listOffersQuerySchema, offerIdParamsSchema } from './schema';

export const offersRouter = Router();

offersRouter.use(requireAuth());

offersRouter.get('/', validate({ query: listOffersQuerySchema }), controller.list);
offersRouter.get('/:id', validate({ params: offerIdParamsSchema }), controller.detail);
offersRouter.post(
  '/',
  requireAuth('recruiter', 'coordinator'),
  validate({ body: createOfferSchema }),
  controller.create,
);
