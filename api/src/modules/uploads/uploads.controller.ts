import type { RequestHandler } from 'express';
import { type z } from 'zod';
import { asyncHandler } from '../../shared/asyncHandler';
import { currentUser } from '../../shared/auth';
import { apiError } from '../../shared/errors';
import { readValidated } from '../../shared/validate';
import { MAX_UPLOAD_BYTES, signCvSchema, uploadKeyParamsSchema, uploadQuerySchema } from './schema';
import { completeUpload, downloadCv, signCv } from './uploads.service';

type SignCvBody = z.infer<typeof signCvSchema>;
type UploadKeyParams = z.infer<typeof uploadKeyParamsSchema>;
type UploadQuery = z.infer<typeof uploadQuerySchema>;

function readUploadKey(params: UploadKeyParams): string {
  return 'key' in params ? params.key : `${params.ownerId}/${params.fileName}`;
}

export const signCvHandler: RequestHandler = asyncHandler(async (req, res) => {
  const body = readValidated<SignCvBody>(res, 'body');
  const result = await signCv(body, currentUser(req));
  res.json(result);
});

export const uploadCvHandler: RequestHandler = asyncHandler(async (req, res) => {
  if (!req.is('application/pdf')) {
    throw apiError('UNSUPPORTED_MEDIA_TYPE', 'Only application/pdf CV files are accepted');
  }

  const body = req.body;

  if (!Buffer.isBuffer(body)) {
    throw apiError('BAD_REQUEST', 'A PDF body is required');
  }

  if (body.length > MAX_UPLOAD_BYTES) {
    throw apiError('PAYLOAD_TOO_LARGE', 'CV file exceeds 5 MB');
  }

  const params = readValidated<UploadKeyParams>(res, 'params');
  const query = readValidated<UploadQuery>(res, 'query');
  const result = await completeUpload(readUploadKey(params), query.expires, query.signature, body);
  res.json(result);
});

export const downloadCvHandler: RequestHandler = asyncHandler(async (req, res) => {
  const params = readValidated<UploadKeyParams>(res, 'params');
  const result = await downloadCv(readUploadKey(params), currentUser(req));

  res.setHeader('Content-Type', 'application/pdf');
  res.setHeader('Content-Disposition', `inline; filename="${result.fileName}"`);
  res.send(result.body);
});
