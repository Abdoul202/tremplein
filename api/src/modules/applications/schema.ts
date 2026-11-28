import { z } from 'zod';
import { paginationSchema } from '../../shared/pagination';
import { objectIdSchema } from '../../shared/validate';
import { APPLICATION_STATUSES } from './application.model';

export const createApplicationSchema = z.object({
  offerId: objectIdSchema,
  cvUrl: z.string().url().min(1).max(2000),
  cvKey: z.string().min(1).max(500).optional(),
  coverLetter: z.string().max(5000).optional(),
});

export const applicationIdParamsSchema = z.object({
  id: objectIdSchema,
});

export const updateApplicationStatusSchema = z.object({
  status: z.enum(APPLICATION_STATUSES),
});

export const listApplicationsQuerySchema = paginationSchema.extend({
  status: z.enum(APPLICATION_STATUSES).optional(),
});
