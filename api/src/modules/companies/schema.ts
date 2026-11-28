import { z } from 'zod';
import { paginationSchema } from '../../shared/pagination';
import { objectIdSchema } from '../../shared/validate';

export const createCompanySchema = z.object({
  name: z.string().min(2).max(120),
  city: z.string().min(1).max(100),
  description: z.string().max(1000).optional(),
});

export const updateCompanySchema = z.object({
  name: z.string().min(2).max(120).optional(),
  city: z.string().min(1).max(100).optional(),
  description: z.string().max(1000).optional(),
});

export const listCompaniesQuerySchema = paginationSchema.extend({
  city: z.string().min(1).max(100).optional(),
  q: z.string().min(1).max(100).optional(),
});

export const companyIdParamsSchema = z.object({
  id: objectIdSchema,
});
