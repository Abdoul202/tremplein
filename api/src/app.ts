import cors from 'cors';
import express from 'express';
import rateLimit from 'express-rate-limit';
import helmet from 'helmet';
import { errorMiddleware, notFoundHandler, apiError } from './shared/errors';
import { adminRouter } from './modules/admin/admin.routes';
import { applicationsRouter } from './modules/applications/applications.routes';
import { authRouter } from './modules/auth/auth.routes';
import { companiesRouter } from './modules/companies/companies.routes';
import { coordinatorRouter } from './modules/coordinator/coordinator.routes';
import { applicationInterviewsRouter, interviewsRouter } from './modules/interviews/interviews.routes';
import { offersRouter } from './modules/offers/offers.routes';
import { uploadsRouter } from './modules/uploads/uploads.routes';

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
  app.use('/api/v1/uploads', uploadsRouter);
  app.use(express.json({ limit: '1mb' }));

  app.get('/api/v1/health', (_req, res) => {
    res.json({ status: 'ok' });
  });

  app.use('/admin', adminRouter);

  app.use('/api/v1/auth', authLimiter, authRouter);
  app.use('/api/v1/companies', companiesRouter);
  app.use('/api/v1/offers', offersRouter);
  app.use('/api/v1/applications/:id/interviews', applicationInterviewsRouter);
  app.use('/api/v1/applications', applicationsRouter);
  app.use('/api/v1/interviews', interviewsRouter);
  app.use('/api/v1/coordinator', coordinatorRouter);

  app.use(notFoundHandler);
  app.use(errorMiddleware);

  return app;
}
