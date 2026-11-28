import type { NextFunction, Request, RequestHandler, Response } from 'express';
import { type ZodType, ZodError, z } from 'zod';
import { apiError } from './errors';

export interface ValidatedInputs {
  body?: unknown;
  query?: unknown;
  params?: unknown;
}

export const objectIdSchema = z.string().regex(/^[0-9a-f]{24}$/i, 'Invalid id');

declare global {
  namespace Express {
    interface Locals {
      validated?: ValidatedInputs;
    }
  }
}

interface ValidationSchemas {
  body?: ZodType;
  query?: ZodType;
  params?: ZodType;
}

export function validate(schemas: ValidationSchemas): RequestHandler {
  return (req: Request, res: Response, next: NextFunction): void => {
    try {
      const validated: ValidatedInputs = {};

      if (schemas.body) {
        validated.body = schemas.body.parse(req.body ?? {});
      }
      if (schemas.query) {
        validated.query = schemas.query.parse(req.query);
      }
      if (schemas.params) {
        validated.params = schemas.params.parse(req.params);
      }

      res.locals.validated = validated;
      next();
    } catch (error) {
      if (error instanceof ZodError) {
        next(apiError('VALIDATION_ERROR', 'Validation failed', error.flatten()));
        return;
      }
      next(error);
    }
  };
}

export function readValidated<T>(res: Response, field: keyof ValidatedInputs): T {
  return res.locals.validated?.[field] as T;
}
