import { randomUUID } from 'node:crypto';
import { mkdir, readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';
import { Types } from 'mongoose';
import { env } from '../../config/env';
import type { AuthUser } from '../../shared/auth';
import { apiError } from '../../shared/errors';
import { ApplicationModel } from '../applications/application.model';
import { MAX_UPLOAD_BYTES } from './schema';
import { createUploadSignature, verifyUploadSignature } from './signature';
import { UploadModel, type Upload } from './upload.model';

function usesMongoStorage(): boolean {
  return env.storageDriver === 'mongo';
}

// Lean documents surface Buffer fields as BSON Binary objects; res.send would
// JSON-stringify those into base64 instead of streaming raw bytes.
function toBuffer(value: unknown): Buffer {
  if (Buffer.isBuffer(value)) {
    return value;
  }
  const binary = value as { buffer?: Uint8Array | ArrayBuffer };
  if (binary?.buffer) {
    return Buffer.from(binary.buffer as Uint8Array);
  }
  return Buffer.from(value as Uint8Array);
}

const SIGNED_URL_TTL_SECONDS = 15 * 60;
const PDF_CONTENT_TYPE = 'application/pdf';

interface SignCvInput {
  fileName: string;
  contentType: typeof PDF_CONTENT_TYPE;
  size: number;
}

interface SignedUploadDto {
  url: string;
  key: string;
  status: 'pending';
  expiresAt: string;
}

interface CompletedUploadDto {
  key: string;
  status: 'completed';
}

interface DownloadedCv {
  body: Buffer;
  fileName: string;
}

function requireSigningSecret(): string {
  if (!env.uploadSigningSecret) {
    throw apiError('INTERNAL_ERROR', 'CV upload signing is not configured');
  }
  return env.uploadSigningSecret;
}

function resolveUploadPath(key: string): string {
  const root = env.uploadDir ? path.resolve(env.uploadDir) : path.join(process.cwd(), 'uploads');
  const target = path.resolve(root, key);

  if (!target.startsWith(`${root}${path.sep}`)) {
    throw apiError('FORBIDDEN', 'Invalid CV upload key');
  }

  return target;
}

function isMissingFile(error: unknown): boolean {
  return typeof error === 'object' && error !== null && 'code' in error && error.code === 'ENOENT';
}

export async function signCv(input: SignCvInput, user: AuthUser): Promise<SignedUploadDto> {
  const secret = requireSigningSecret();
  const key = `${user.id}/${randomUUID()}.pdf`;
  const expires = Math.floor(Date.now() / 1000) + SIGNED_URL_TTL_SECONDS;
  const expiresAt = new Date(expires * 1000);
  const signature = createUploadSignature(secret, key, expires, PDF_CONTENT_TYPE);

  await UploadModel.create({
    key,
    ownerId: new Types.ObjectId(user.id),
    mime: PDF_CONTENT_TYPE,
    size: input.size,
    status: 'pending',
    expiresAt,
  });

  const url = `/api/v1/uploads/cv/${key}?expires=${expires}&signature=${signature}`;
  return { url, key, status: 'pending', expiresAt: expiresAt.toISOString() };
}

export async function completeUpload(
  key: string,
  expiresValue: string,
  signature: string,
  body: Buffer,
): Promise<CompletedUploadDto> {
  const secret = requireSigningSecret();
  const expires = Number(expiresValue);

  if (!Number.isInteger(expires) || expires <= 0 || expires * 1000 <= Date.now()) {
    throw apiError('FORBIDDEN', 'CV upload URL is invalid or expired');
  }

  if (!verifyUploadSignature(secret, key, expires, signature, PDF_CONTENT_TYPE)) {
    throw apiError('FORBIDDEN', 'Invalid CV upload signature');
  }

  const upload = (await UploadModel.findOne({ key }).lean().exec()) as unknown as Upload | null;

  if (!upload) {
    throw apiError('NOT_FOUND', 'CV upload not found');
  }

  if (upload.mime !== PDF_CONTENT_TYPE) {
    throw apiError('UNSUPPORTED_MEDIA_TYPE', 'Only application/pdf CV files are accepted');
  }

  if (upload.expiresAt.getTime() <= Date.now()) {
    throw apiError('FORBIDDEN', 'CV upload URL is expired');
  }

  if (upload.status !== 'pending') {
    throw apiError('CONFLICT', 'CV upload URL has already been used');
  }

  if (body.length > MAX_UPLOAD_BYTES) {
    throw apiError('PAYLOAD_TOO_LARGE', 'CV file exceeds 5 MB');
  }

  const claimed = (await UploadModel.findOneAndUpdate(
    { key, status: 'pending' },
    {
      $set: {
        status: 'completed',
        ...(usesMongoStorage() ? { data: body } : {}),
      },
    },
    { new: true },
  )
    .lean()
    .exec()) as unknown as Upload | null;

  if (!claimed) {
    throw apiError('CONFLICT', 'CV upload URL has already been used');
  }

  if (!usesMongoStorage()) {
    const filePath = resolveUploadPath(key);
    await mkdir(path.dirname(filePath), { recursive: true });
    await writeFile(filePath, body);
  }

  return { key, status: 'completed' };
}

export async function downloadCv(key: string, user: AuthUser): Promise<DownloadedCv> {
  const upload = (await UploadModel.findOne({ key }).lean().exec()) as unknown as Upload | null;

  if (!upload || upload.status !== 'completed') {
    throw apiError('NOT_FOUND', 'CV file not found');
  }

  const isOwnerStudent = user.role === 'student' && String(upload.ownerId) === user.id;
  let isAuthorized = isOwnerStudent;

  if (!isAuthorized && user.role === 'coordinator') {
    isAuthorized = Boolean(await ApplicationModel.exists({ cvKey: key }));
  }

  if (!isAuthorized && user.role === 'recruiter' && user.companyId) {
    isAuthorized = Boolean(
      await ApplicationModel.exists({
        cvKey: key,
        companyId: new Types.ObjectId(user.companyId),
      }),
    );
  }

  if (!isAuthorized) {
    throw apiError('FORBIDDEN', 'You cannot access this CV file');
  }

  if (usesMongoStorage()) {
    const stored = (await UploadModel.findOne({ key }).lean().exec()) as unknown as (Upload & {
      data?: unknown;
    }) | null;

    if (!stored?.data) {
      throw apiError('NOT_FOUND', 'CV file not found');
    }

    return { body: toBuffer(stored.data), fileName: key.slice(key.lastIndexOf('/') + 1) };
  }

  const filePath = resolveUploadPath(key);

  try {
    const body = await readFile(filePath);
    return { body, fileName: key.slice(key.lastIndexOf('/') + 1) };
  } catch (error) {
    if (isMissingFile(error)) {
      throw apiError('NOT_FOUND', 'CV file not found');
    }
    throw error;
  }
}
