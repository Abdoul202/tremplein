import { Router } from 'express';
import { requireAuth } from '../../shared/auth';
import { validate } from '../../shared/validate';
import * as controller from './offers.controller';
import {
  createOfferSchema,
  listOffersQuerySchema,
  offerIdParamsSchema,
  updateOfferSchema,
} from './schema';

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
offersRouter.patch(
  '/:id',
  requireAuth('recruiter', 'coordinator'),
  validate({ params: offerIdParamsSchema, body: updateOfferSchema }),
  controller.update,
);
offersRouter.delete(
  '/:id',
  requireAuth('recruiter', 'coordinator'),
  validate({ params: offerIdParamsSchema }),
  controller.remove,
);
offersRouter.post(
  '/:id/validate',
  requireAuth('coordinator'),
  validate({ params: offerIdParamsSchema }),
  controller.validate,
);
