import express, { Router } from 'express';
import { requireAuth } from '../../shared/auth';
import { validate } from '../../shared/validate';
import { MAX_UPLOAD_BYTES, signCvSchema, uploadKeyParamsSchema, uploadQuerySchema } from './schema';
import { downloadCvHandler, signCvHandler, uploadCvHandler } from './uploads.controller';

export const uploadsRouter = Router();

const rawPdf = express.raw({ type: 'application/pdf', limit: MAX_UPLOAD_BYTES });
const jsonBody = express.json({ limit: '1mb' });

uploadsRouter.post(
  '/cv/sign',
  requireAuth('student'),
  jsonBody,
  validate({ body: signCvSchema }),
  signCvHandler,
);

uploadsRouter.put(
  '/cv/:key',
  rawPdf,
  validate({ params: uploadKeyParamsSchema, query: uploadQuerySchema }),
  uploadCvHandler,
);

uploadsRouter.put(
  '/cv/:ownerId/:fileName',
  rawPdf,
  validate({ params: uploadKeyParamsSchema, query: uploadQuerySchema }),
  uploadCvHandler,
);

uploadsRouter.get('/cv/:key', requireAuth(), validate({ params: uploadKeyParamsSchema }), downloadCvHandler);

uploadsRouter.get(
  '/cv/:ownerId/:fileName',
  requireAuth(),
  validate({ params: uploadKeyParamsSchema }),
  downloadCvHandler,
);
