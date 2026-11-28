import { createHash, randomUUID } from 'node:crypto';
import jwt, { type JwtPayload, type SignOptions } from 'jsonwebtoken';
import { env } from '../config/env';
import { apiError } from '../shared/errors';
import { isRole, type Role } from '../modules/users/user.model';

interface AccessPayload {
  sub: string;
  role: Role;
  tokenVersion: number;
  type: 'access';
}

interface RefreshPayload {
  sub: string;
  jti: string;
  type: 'refresh';
}

interface TokenUser {
  id: string;
  role: Role;
  tokenVersion: number;
}

export interface TokenPair {
  accessToken: string;
  refreshToken: string;
}

function sign(payload: object, secret: string, ttl: string): string {
  const options: SignOptions = { expiresIn: ttl as SignOptions['expiresIn'] };
  return jwt.sign(payload, secret, options);
}

export function signAccess(user: TokenUser): string {
  return sign(
    { sub: user.id, role: user.role, tokenVersion: user.tokenVersion, type: 'access' },
    env.jwtAccessSecret,
    env.accessTtl,
  );
}

export function signRefresh(user: TokenUser): string {
  return sign({ sub: user.id, jti: randomUUID(), type: 'refresh' }, env.jwtRefreshSecret, env.refreshTtl);
}

export function issueTokens(user: TokenUser): TokenPair {
  return { accessToken: signAccess(user), refreshToken: signRefresh(user) };
}

function decode(token: string, secret: string): JwtPayload | string {
  try {
    return jwt.verify(token, secret);
  } catch {
    throw apiError('UNAUTHORIZED', 'Invalid or expired token');
  }
}

export function verifyAccess(token: string): AccessPayload {
  const decoded = decode(token, env.jwtAccessSecret);
  if (
    typeof decoded === 'string' ||
    decoded.type !== 'access' ||
    typeof decoded.sub !== 'string' ||
    !isRole(decoded.role) ||
    typeof decoded.tokenVersion !== 'number'
  ) {
    throw apiError('UNAUTHORIZED', 'Invalid access token');
  }
  return { sub: decoded.sub, role: decoded.role, tokenVersion: decoded.tokenVersion, type: 'access' };
}

export function verifyRefresh(token: string): RefreshPayload {
  const decoded = decode(token, env.jwtRefreshSecret);
  if (
    typeof decoded === 'string' ||
    decoded.type !== 'refresh' ||
    typeof decoded.sub !== 'string' ||
    typeof decoded.jti !== 'string'
  ) {
    throw apiError('UNAUTHORIZED', 'Invalid refresh token');
  }
  return { sub: decoded.sub, jti: decoded.jti, type: 'refresh' };
}

export function hashToken(token: string): string {
  return createHash('sha256').update(token).digest('hex');
}

export function tokenExpiration(token: string): Date {
  const decoded = jwt.decode(token);
  if (typeof decoded !== 'object' || decoded === null || typeof decoded.exp !== 'number') {
    throw apiError('UNAUTHORIZED', 'Invalid token');
  }
  return new Date(decoded.exp * 1000);
}
