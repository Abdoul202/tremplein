import { Router } from 'express';
import { requireAuth } from '../../shared/auth';
import { validate } from '../../shared/validate';
import * as controller from './companies.controller';
import { companyIdParamsSchema, createCompanySchema, listCompaniesQuerySchema } from './schema';

export const companiesRouter = Router();

companiesRouter.use(requireAuth());

companiesRouter.get('/', validate({ query: listCompaniesQuerySchema }), controller.list);
companiesRouter.get('/:id', validate({ params: companyIdParamsSchema }), controller.detail);
companiesRouter.post(
  '/',
  requireAuth('coordinator'),
  validate({ body: createCompanySchema }),
  controller.create,
);
