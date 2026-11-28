import { config as loadDotenv } from 'dotenv';
import { z } from 'zod';

loadDotenv();

const envSchema = z.object({
  PORT: z.coerce.number().int().min(1).max(65535).default(3000),
  MONGODB_URI: z.string().min(1),
  JWT_ACCESS_SECRET: z.string().min(32),
  JWT_REFRESH_SECRET: z.string().min(32),
  ACCESS_TTL: z.string().min(1).default('15m'),
  REFRESH_TTL: z.string().min(1).default('7d'),
  UPLOAD_SIGNING_SECRET: z.string().min(32).optional(),
  UPLOAD_DIR: z.string().min(1).optional(),
  STORAGE_DRIVER: z.enum(['disk', 'mongo']).default('disk'),
});

const parsed = envSchema.safeParse(process.env);

if (!parsed.success) {
  const details = parsed.error.issues.map((issue) => `${issue.path.join('.')}: ${issue.message}`).join('; ');
  throw new Error(`Invalid environment configuration: ${details}`);
}

const values = parsed.data;

if (process.env.NODE_ENV === 'production' && !values.UPLOAD_SIGNING_SECRET) {
  throw new Error('Invalid environment configuration: UPLOAD_SIGNING_SECRET: required in production');
}

export const env = Object.freeze({
  port: values.PORT,
  mongodbUri: values.MONGODB_URI,
  jwtAccessSecret: values.JWT_ACCESS_SECRET,
  jwtRefreshSecret: values.JWT_REFRESH_SECRET,
  accessTtl: values.ACCESS_TTL,
  refreshTtl: values.REFRESH_TTL,
  uploadSigningSecret: values.UPLOAD_SIGNING_SECRET,
  uploadDir: values.UPLOAD_DIR,
  storageDriver: values.STORAGE_DRIVER,
});
