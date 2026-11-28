import { Router, urlencoded } from 'express';
import rateLimit from 'express-rate-limit';
import { requireAdmin } from './admin.session';
import * as controller from './admin.controller';

const adminRouter = Router();

// Admin forms post urlencoded bodies; the global JSON parser ignores them.
adminRouter.use(urlencoded({ extended: false }));

const loginLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 20,
  standardHeaders: 'draft-7',
  legacyHeaders: false,
});

adminRouter.get('/login', controller.showLogin);
adminRouter.post('/login', loginLimiter, controller.login);

adminRouter.use(requireAdmin);

adminRouter.get('/', controller.dashboard);
adminRouter.get('/offers', controller.listOffers);
adminRouter.post('/offers/:id/validate', controller.validateOfferAction);
adminRouter.post('/offers/:id/close', controller.closeOfferAction);
adminRouter.post('/offers/:id/delete', controller.deleteOfferAction);
adminRouter.get('/companies', controller.listCompanies);
adminRouter.post('/companies/create', controller.createCompanyAction);
adminRouter.post('/companies/:id/rename', controller.renameCompanyAction);
adminRouter.post('/companies/:id/attach', controller.attachRecruiterAction);
adminRouter.get('/applications', controller.listApplications);
adminRouter.post('/logout', controller.logout);

export { adminRouter };
