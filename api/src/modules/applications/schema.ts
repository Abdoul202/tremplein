import { z } from 'zod';
import { paginationSchema } from '../../shared/pagination';
import { objectIdSchema } from '../../shared/validate';
import { uploadKeySchema } from '../uploads/schema';
import { APPLICATION_STATUSES } from './application.model';

export const createApplicationSchema = z
  .object({
    offerId: objectIdSchema,
    cvUrl: z.string().url().min(1).max(2000).optional(),
    cvKey: uploadKeySchema.optional(),
    coverLetter: z.string().max(5000).optional(),
  })
  .refine((input) => Boolean(input.cvUrl) !== Boolean(input.cvKey), {
    message: 'Provide exactly one of cvUrl or cvKey',
    path: ['cvKey'],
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
