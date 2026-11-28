import { Router } from 'express';
import { requireAuth } from '../../shared/auth';
import { validate } from '../../shared/validate';
import * as controller from './auth.controller';
import { loginSchema, logoutSchema, refreshSchema, registerSchema } from './schema';

export const authRouter = Router();

authRouter.post('/register', validate({ body: registerSchema }), controller.register);
authRouter.post('/login', validate({ body: loginSchema }), controller.login);
authRouter.post('/refresh', validate({ body: refreshSchema }), controller.refresh);
authRouter.post('/logout', requireAuth(), validate({ body: logoutSchema }), controller.logout);
authRouter.get('/me', requireAuth(), controller.me);
