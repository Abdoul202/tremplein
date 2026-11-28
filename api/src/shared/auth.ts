import type { RequestHandler } from 'express';
import { asyncHandler } from './asyncHandler';
import { apiError } from './errors';
import { verifyAccess } from './token';
import { UserModel, type Role } from '../modules/users/user.model';

export interface AuthUser {
  id: string;
  role: Role;
  companyId?: string;
  tokenVersion: number;
}

declare global {
  namespace Express {
    interface Request {
      user?: AuthUser;
    }
  }
}

export function currentUser(req: { user?: AuthUser }): AuthUser {
  if (!req.user) {
    throw apiError('UNAUTHORIZED', 'Authentication required');
  }
  return req.user;
}

export function requireAuth(...allowedRoles: Role[]): RequestHandler {
  return asyncHandler(async (req, _res, next) => {
    const authorization = req.header('authorization');
    const token = authorization?.startsWith('Bearer ') ? authorization.slice(7).trim() : '';

    if (!token) {
      throw apiError('UNAUTHORIZED', 'Authentication required');
    }

    const payload = verifyAccess(token);
    const user = await UserModel.findById(payload.sub).lean().exec();

    if (!user || user.tokenVersion !== payload.tokenVersion) {
      throw apiError('UNAUTHORIZED', 'Invalid or expired access token');
    }

    req.user = {
      id: String(user._id),
      role: user.role,
      tokenVersion: user.tokenVersion,
      ...(user.companyId ? { companyId: String(user.companyId) } : {}),
    };

    if (allowedRoles.length > 0 && !allowedRoles.includes(user.role)) {
      throw apiError('FORBIDDEN', 'Insufficient permissions for this role');
    }

    next();
  });
}
