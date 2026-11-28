import { z } from 'zod';
import { paginationSchema } from '../../shared/pagination';
import { objectIdSchema } from '../../shared/validate';
import { OFFER_STATUSES } from './offer.model';

export const createOfferSchema = z.object({
  title: z.string().min(3).max(150),
  field: z.string().min(1).max(80),
  city: z.string().min(1).max(100),
  durationMonths: z.number().int().min(1).max(36),
  description: z.string().min(10).max(5000),
  companyId: objectIdSchema.optional(),
});

export const updateOfferSchema = z.object({
  title: z.string().min(3).max(150).optional(),
  field: z.string().min(1).max(80).optional(),
  city: z.string().min(1).max(100).optional(),
  durationMonths: z.number().int().min(1).max(36).optional(),
  description: z.string().min(10).max(5000).optional(),
  status: z.enum(OFFER_STATUSES).optional(),
});

export const listOffersQuerySchema = paginationSchema.extend({
  field: z.string().min(1).max(80).optional(),
  city: z.string().min(1).max(100).optional(),
  status: z.enum(OFFER_STATUSES).optional(),
  durationMonths: z.coerce.number().int().min(1).max(36).optional(),
  q: z.string().min(1).max(100).optional(),
  mine: z.enum(['1', 'true']).optional(),
  sort: z.enum(['newest', 'oldest', 'createdAt', '-createdAt']).default('-createdAt'),
});

export const offerIdParamsSchema = z.object({
  id: objectIdSchema,
});
