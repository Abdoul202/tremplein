import { randomBytes } from 'node:crypto';
import type { NextFunction, Request, RequestHandler, Response } from 'express';
import jwt, { type JwtPayload } from 'jsonwebtoken';
import { env } from '../../config/env';
import { apiError } from '../../shared/errors';
import { UserModel, type Role } from '../users/user.model';

const SESSION_TTL_SECONDS = 8 * 60 * 60;
const SESSION_COOKIE = 'admin_session';
const CSRF_COOKIE = 'admin_csrf';

export interface AdminUser {
  id: string;
  fullName: string;
}

declare global {
  namespace Express {
    interface Request {
      adminUser?: AdminUser;
    }
  }
}

interface AdminPayload extends JwtPayload {
  sub: string;
  type: 'admin';
}

export function parseCookies(header: string | undefined): Record<string, string> {
  const result: Record<string, string> = {};

  if (!header) {
    return result;
  }

  for (const part of header.split(';')) {
    const index = part.indexOf('=');
    if (index === -1) {
      continue;
    }
    result[part.slice(0, index).trim()] = decodeURIComponent(part.slice(index + 1).trim());
  }

  return result;
}

export function verifyAdminToken(token: string | undefined): AdminUser | null {
  if (!token) {
    return null;
  }

  try {
    const decoded = jwt.verify(token, env.jwtAccessSecret);
    if (typeof decoded === 'string' || decoded.type !== 'admin' || typeof decoded.sub !== 'string') {
      return null;
    }
    return { id: decoded.sub, fullName: typeof decoded.fullName === 'string' ? decoded.fullName : '' };
  } catch {
    return null;
  }
}

export function signAdminSession(userId: string, fullName: string): string {
  return jwt.sign({ sub: userId, fullName, type: 'admin' }, env.jwtAccessSecret, {
    expiresIn: `${SESSION_TTL_SECONDS}s` as jwt.SignOptions['expiresIn'],
  });
}

export function setSessionCookie(res: Response, token: string): void {
  res.cookie(SESSION_COOKIE, token, {
    httpOnly: true,
    sameSite: 'strict',
    path: '/admin',
    maxAge: SESSION_TTL_SECONDS * 1000,
  });
}

export function clearSessionCookie(res: Response): void {
  res.clearCookie(SESSION_COOKIE, { httpOnly: true, sameSite: 'strict', path: '/admin' });
}

export function currentCsrfToken(req: Request): string {
  return parseCookies(req.headers.cookie)[CSRF_COOKIE] ?? '';
}

export function setCsrfCookie(req: Request, res: Response): string {
  const existing = currentCsrfToken(req);
  const token = existing || randomBytes(16).toString('hex');

  if (!existing) {
    res.cookie(CSRF_COOKIE, token, { httpOnly: true, sameSite: 'strict', path: '/admin', maxAge: SESSION_TTL_SECONDS * 1000 });
  }

  return token;
}

export function assertCsrf(req: Request): void {
  const cookieToken = currentCsrfToken(req);
  const bodyToken = typeof req.body?._csrf === 'string' ? req.body._csrf : '';

  if (!cookieToken || !bodyToken || cookieToken !== bodyToken) {
    throw apiError('FORBIDDEN', 'Invalid or missing CSRF token');
  }
}

function isAdminRole(role: Role): boolean {
  return role === 'coordinator';
}

export const requireAdmin: RequestHandler = async (req: Request, res: Response, next: NextFunction) => {
  const cookies = parseCookies(req.headers.cookie);
  const admin = verifyAdminToken(cookies[SESSION_COOKIE]);

  if (!admin) {
    res.redirect(302, '/admin/login');
    return;
  }

  const user = await UserModel.findById(admin.id).lean().exec();

  if (!user || !isAdminRole(user.role)) {
    res.redirect(302, '/admin/login');
    return;
  }

  req.adminUser = { id: String(user._id), fullName: user.fullName };
  next();
};
