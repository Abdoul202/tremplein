import { z } from 'zod';
import { paginationSchema } from '../../shared/pagination';
import { objectIdSchema } from '../../shared/validate';
import { APPLICATION_STATUSES } from '../applications/application.model';

export const placementsQuerySchema = paginationSchema.extend({
  status: z.enum(APPLICATION_STATUSES).optional(),
  companyId: objectIdSchema.optional(),
});
