import { Router } from 'express';
import { requireAuth } from '../../shared/auth';
import { validate } from '../../shared/validate';
import * as controller from './applications.controller';
import {
  applicationIdParamsSchema,
  createApplicationSchema,
  listApplicationsQuerySchema,
  updateApplicationStatusSchema,
} from './schema';

export const applicationsRouter = Router();

applicationsRouter.use(requireAuth());

applicationsRouter.post('/', requireAuth('student'), validate({ body: createApplicationSchema }), controller.create);
applicationsRouter.get(
  '/mine',
  requireAuth('student'),
  validate({ query: listApplicationsQuerySchema }),
  controller.listMine,
);
applicationsRouter.get(
  '/company',
  requireAuth('recruiter'),
  validate({ query: listApplicationsQuerySchema }),
  controller.listCompany,
);
applicationsRouter.get('/:id', validate({ params: applicationIdParamsSchema }), controller.detail);
applicationsRouter.patch(
  '/:id/status',
  requireAuth('recruiter'),
  validate({ params: applicationIdParamsSchema, body: updateApplicationStatusSchema }),
  controller.updateStatus,
);
