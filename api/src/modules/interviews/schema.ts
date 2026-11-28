import { z } from 'zod';
import { paginationSchema } from '../../shared/pagination';
import { objectIdSchema } from '../../shared/validate';
import { INTERVIEW_MODES } from './interview.model';

export const createInterviewSchema = z.object({
  scheduledAt: z.coerce.date(),
  mode: z.enum(INTERVIEW_MODES),
  location: z.string().min(1).max(300).optional(),
  note: z.string().max(2000).optional(),
});

export const updateInterviewSchema = z.object({
  status: z.enum(['confirmed', 'declined', 'cancelled']),
});

export const interviewIdParamsSchema = z.object({
  id: objectIdSchema,
});

export const listInterviewsQuerySchema = paginationSchema;
