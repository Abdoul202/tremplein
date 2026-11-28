import type { ErrorRequestHandler, RequestHandler } from 'express';
import { ZodError } from 'zod';

export const ERROR_CODES = {
  BAD_REQUEST: 'BAD_REQUEST',
  UNAUTHORIZED: 'UNAUTHORIZED',
  FORBIDDEN: 'FORBIDDEN',
  NOT_FOUND: 'NOT_FOUND',
  CONFLICT: 'CONFLICT',
  PAYLOAD_TOO_LARGE: 'PAYLOAD_TOO_LARGE',
  UNSUPPORTED_MEDIA_TYPE: 'UNSUPPORTED_MEDIA_TYPE',
  VALIDATION_ERROR: 'VALIDATION_ERROR',
  TOO_MANY_REQUESTS: 'TOO_MANY_REQUESTS',
  INTERNAL_ERROR: 'INTERNAL_ERROR',
} as const;

export type ErrorCode = (typeof ERROR_CODES)[keyof typeof ERROR_CODES];

const STATUS_BY_CODE: Record<ErrorCode, number> = {
  BAD_REQUEST: 400,
  UNAUTHORIZED: 401,
  FORBIDDEN: 403,
  NOT_FOUND: 404,
  CONFLICT: 409,
  PAYLOAD_TOO_LARGE: 413,
  UNSUPPORTED_MEDIA_TYPE: 415,
  VALIDATION_ERROR: 422,
  TOO_MANY_REQUESTS: 429,
  INTERNAL_ERROR: 500,
};

export class ApiError extends Error {
  readonly status: number;
  readonly code: ErrorCode;
  readonly details?: unknown;

  constructor(code: ErrorCode, message: string, details?: unknown) {
    super(message);
    this.name = 'ApiError';
    this.code = code;
    this.status = STATUS_BY_CODE[code];
    this.details = details;
  }
}

export function apiError(code: ErrorCode, message: string, details?: unknown): ApiError {
  return new ApiError(code, message, details);
}

export function isDuplicateKeyError(error: unknown): boolean {
  return typeof error === 'object' && error !== null && 'code' in error && error.code === 11000;
}

function hasStatus(error: unknown): error is Error & { status: number; type?: string } {
  return error instanceof Error && 'status' in error && typeof (error as { status?: unknown }).status === 'number';
}

function sendError(res: Parameters<ErrorRequestHandler>[2], error: ApiError): void {
  res.status(error.status).json({
    error: {
      code: error.code,
      message: error.message,
      ...(error.details === undefined ? {} : { details: error.details }),
    },
  });
}

export const errorMiddleware: ErrorRequestHandler = (err, _req, res, _next) => {
  if (err instanceof ApiError) {
    sendError(res, err);
    return;
  }

  if (err instanceof ZodError) {
    sendError(res, apiError('VALIDATION_ERROR', 'Validation failed', err.flatten()));
    return;
  }

  if (hasStatus(err) && err.status === 413) {
    sendError(res, apiError('PAYLOAD_TOO_LARGE', 'Request body is too large'));
    return;
  }

  if (hasStatus(err) && err.status === 415) {
    sendError(res, apiError('UNSUPPORTED_MEDIA_TYPE', 'Unsupported media type'));
    return;
  }

  if (err instanceof SyntaxError && hasStatus(err) && err.status === 400) {
    sendError(res, apiError('BAD_REQUEST', 'Malformed JSON body'));
    return;
  }

  console.error(err);
  sendError(res, apiError('INTERNAL_ERROR', 'Internal server error'));
};

export const notFoundHandler: RequestHandler = (_req, _res, next) => {
  next(apiError('NOT_FOUND', 'Route not found'));
};
