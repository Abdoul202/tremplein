import { z } from 'zod';

export const registerSchema = z
  .object({
    email: z.string().email().max(254).transform((value) => value.toLowerCase()),
    password: z.string().min(8).max(128),
    fullName: z.string().min(2).max(120),
    accountType: z.enum(['student', 'recruiter']).default('student'),
    companyName: z.string().min(2).max(120).optional(),
  })
  .refine((input) => input.accountType !== 'recruiter' || Boolean(input.companyName), {
    message: 'companyName is required for recruiter accounts',
    path: ['companyName'],
  });

export const loginSchema = z.object({
  email: z.string().email().max(254).transform((value) => value.toLowerCase()),
  password: z.string().min(1).max(128),
});

export const refreshSchema = z.object({
  refreshToken: z.string().min(10),
});

export const logoutSchema = z.object({
  refreshToken: z.string().min(10).optional(),
});
