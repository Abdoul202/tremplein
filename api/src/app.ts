import cors from 'cors';
import express from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import { errorMiddleware, notFoundHandler, apiError } from './shared/errors';
import { authRouter } from './modules/auth/auth.routes';
import { companiesRouter } from './modules/companies/companies.routes';
import { offersRouter } from './modules/offers/offers.routes';

const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 100,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
  handler: (_req, _res, next) => {
    next(apiError('TOO_MANY_REQUESTS', 'Too many authentication requests'));
  },
});

export function createApp(): express.Express {
  const app = express();

  app.disable('x-powered-by');
  app.use(helmet());
  app.use(cors());
  app.use(express.json({ limit: '1mb' }));

  app.use('/api/v1/auth', authLimiter, authRouter);
  app.use('/api/v1/companies', companiesRouter);
  app.use('/api/v1/offers', offersRouter);

  app.use(notFoundHandler);
  app.use(errorMiddleware);

  return app;
}
