import { z } from 'zod';
import { objectIdSchema } from '../../shared/validate';

export const MAX_UPLOAD_BYTES = 5 * 1024 * 1024;

export const uploadKeySchema = z
  .string()
  .regex(/^[0-9a-f]{24}\/[0-9a-f-]{36}\.pdf$/i, 'Invalid CV upload key');

export const signCvSchema = z.object({
  fileName: z.string().min(1).max(255),
  contentType: z.literal('application/pdf'),
  size: z.number().int().min(1).max(MAX_UPLOAD_BYTES),
});

export const uploadKeyParamsSchema = z.union([
  z.object({ key: uploadKeySchema }),
  z.object({
    ownerId: objectIdSchema,
    fileName: z.string().regex(/^[0-9a-f-]{36}\.pdf$/i, 'Invalid CV upload key'),
  }),
]);

export const uploadQuerySchema = z.object({
  expires: z.string().min(1),
  signature: z.string().min(1),
});
