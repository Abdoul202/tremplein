import { randomBytes } from 'node:crypto';
import type { Request, RequestHandler, Response } from 'express';
import type { Types } from 'mongoose';
import { ApiError } from '../../shared/errors';
import { verifyPassword } from '../../shared/password';
import { paginate } from '../../shared/pagination';
import { ApplicationModel, toApplicationDto } from '../applications/application.model';
import { CompanyModel } from '../companies/company.model';
import { OfferModel } from '../offers/offer.model';
import { createCompany, listCompanies as listAllCompanies, updateCompany } from '../companies/companies.service';
import { deleteOffer, updateOffer, validateOffer } from '../offers/offers.service';
import { UserModel } from '../users/user.model';
import { assertCsrf, clearSessionCookie, setCsrfCookie, setSessionCookie, signAdminSession } from './admin.session';
import {
  applicationsPage,
  companiesPage,
  dashboardPage,
  loginPage,
  offersPage,
  type ApplicationRow,
  type CompanyRow,
  type OfferRow,
} from './admin.views';

type FlashKind = 'ok' | 'error';

function readFlash(req: Request): { kind: FlashKind; text: string } | undefined {
  const ok = typeof req.query.ok === 'string' ? req.query.ok : '';
  const error = typeof req.query.error === 'string' ? req.query.error : '';

  if (ok) {
    return { kind: 'ok', text: ok };
  }
  if (error) {
    return { kind: 'error', text: error };
  }
  return undefined;
}

function redirectToFlash(res: Response, path: string, kind: FlashKind, text: string): void {
  res.redirect(302, `${path}?${kind}=${encodeURIComponent(text)}`);
}

function bodyString(req: Request, field: string): string {
  const value = req.body?.[field];
  return typeof value === 'string' ? value.trim() : '';
}

async function runAction(
  req: Request,
  res: Response,
  backPath: string,
  action: () => Promise<void>,
  okMessage: () => string = () => 'Action effectuée',
): Promise<void> {
  try {
    assertCsrf(req);
    await action();
    redirectToFlash(res, backPath, 'ok', okMessage());
  } catch (error) {
    const message = error instanceof ApiError ? error.message : 'Action impossible';
    redirectToFlash(res, backPath, 'error', message);
  }
}

function adminAuthUser(req: Request): { id: string; role: 'coordinator'; tokenVersion: number } {
  return { id: req.adminUser?.id ?? '', role: 'coordinator', tokenVersion: 0 };
}

function viewOptions(req: Request, res: Response) {
  return {
    userName: req.adminUser?.fullName || 'Coordinateur',
    csrf: setCsrfCookie(req, res),
    flash: readFlash(req),
  };
}

export const showLogin: RequestHandler = (req, res) => {
  const csrf = setCsrfCookie(req, res);
  res.send(loginPage(csrf));
};

export const login: RequestHandler = async (req, res) => {
  try {
    assertCsrf(req);
  } catch {
    const csrf = setCsrfCookie(req, res);
    res.status(403).send(loginPage(csrf, 'Session de formulaire expirée, veuillez réessayer.'));
    return;
  }

  const email = bodyString(req, 'email').toLowerCase();
  const password = bodyString(req, 'password');
  const user = await UserModel.findOne({ email }).exec();
  const passwordOk = user ? await verifyPassword(user.passwordHash, password) : false;

  if (!user || !passwordOk || user.role !== 'coordinator') {
    const csrf = setCsrfCookie(req, res);
    res.status(401).send(loginPage(csrf, 'Identifiants invalides ou compte non coordinateur.'));
    return;
  }

  setSessionCookie(res, signAdminSession(String(user._id), user.fullName));
  res.cookie('admin_csrf', randomBytes(16).toString('hex'), {
    httpOnly: true,
    sameSite: 'strict',
    path: '/admin',
    maxAge: 8 * 60 * 60 * 1000,
  });
  res.redirect(302, '/admin');
};

export const logout: RequestHandler = (req, res) => {
  try {
    assertCsrf(req);
  } catch {
    res.redirect(302, '/admin/login');
    return;
  }
  clearSessionCookie(res);
  res.redirect(302, '/admin/login');
};

export const dashboard: RequestHandler = async (req, res, next) => {
  try {
    const [offerBuckets, applicationBuckets, students, recruiters, companies, recentPage] = await Promise.all([
      OfferModel.aggregate<{ _id: string; count: number }>([
        { $group: { _id: '$status', count: { $sum: 1 } } },
        { $sort: { _id: 1 } },
      ]).exec(),
      ApplicationModel.aggregate<{ _id: string; count: number }>([
        { $group: { _id: '$status', count: { $sum: 1 } } },
        { $sort: { _id: 1 } },
      ]).exec(),
      UserModel.countDocuments({ role: 'student' }).exec(),
      UserModel.countDocuments({ role: 'recruiter' }).exec(),
      CompanyModel.countDocuments().exec(),
      paginate(ApplicationModel, {}, 1, 5, { createdAt: -1 }).catch(() => null),
    ]);

    const recent: ApplicationRow[] = recentPage
      ? recentPage.items.map(toApplicationDto).map((dto) => ({
          id: dto.id,
          offerTitle: dto.offerTitle,
          companyName: dto.companyName,
          studentFullName: dto.studentFullName,
          status: dto.status,
          createdAt: dto.createdAt.slice(0, 10),
        }))
      : [];

    const options = viewOptions(req, res);
    res.send(
      dashboardPage(
        {
          offers: offerBuckets.map((bucket) => ({ label: bucket._id, count: bucket.count })),
          applications: applicationBuckets.map((bucket) => ({ label: bucket._id, count: bucket.count })),
          students,
          recruiters,
          companies,
        },
        recent,
        options.csrf,
        options,
      ),
    );
  } catch (error) {
    next(error);
  }
};

export const listOffers: RequestHandler = async (req, res, next) => {
  try {
    const result = await paginate(OfferModel, {}, 1, 100);
    const rows: OfferRow[] = result.items.map((offer) => {
      const document = offer as unknown as {
        _id: Types.ObjectId;
        title: string;
        companyName: string;
        field: string;
        city: string;
        durationMonths: number;
        status: string;
      };
      return {
        id: String(document._id),
        title: document.title,
        companyName: document.companyName,
        field: document.field,
        city: document.city,
        durationMonths: document.durationMonths,
        status: document.status,
      };
    });

    const options = viewOptions(req, res);
    res.send(offersPage(rows, options.csrf, options));
  } catch (error) {
    next(error);
  }
};

function offerAction(
  handler: (id: string, req: Request) => Promise<void>,
  okMessage: () => string,
): RequestHandler {
  return (async (req: Request, res: Response) => {
    await runAction(req, res, '/admin/offers', () => handler(String(req.params.id), req), okMessage);
  }) as unknown as RequestHandler;
}

export const validateOfferAction = offerAction(
  async (id) => {
    await validateOffer(id);
  },
  () => 'Offre validée',
);

export const closeOfferAction = offerAction(
  async (id, req) => {
    await updateOffer(id, { status: 'closed' }, adminAuthUser(req));
  },
  () => 'Offre clôturée',
);

export const deleteOfferAction = offerAction(
  async (id, req) => {
    await deleteOffer(id, adminAuthUser(req));
  },
  () => 'Offre supprimée',
);

export const listCompanies: RequestHandler = async (req, res, next) => {
  try {
    const result = await listAllCompanies({ page: 1, limit: 100 });
    const rows: CompanyRow[] = result.items.map((company) => ({
      id: company.id,
      name: company.name,
      city: company.city,
      recruiters: company.recruiterIds.length,
    }));

    const options = viewOptions(req, res);
    res.send(companiesPage(rows, options.csrf, options));
  } catch (error) {
    next(error);
  }
};

export const createCompanyAction: RequestHandler = (req, res) => {
  const message = { text: 'Entreprise créée' };
  void runAction(
    req,
    res,
    '/admin/companies',
    async () => {
      const name = bodyString(req, 'name');
      const city = bodyString(req, 'city');
      const description = bodyString(req, 'description');

      await createCompany(
        { name, ...(city ? { city } : {}), ...(description ? { description } : {}) },
        req.adminUser?.id ?? '',
      );
      message.text = `Entreprise « ${name} » créée`;
    },
    () => message.text,
  );
};

export const renameCompanyAction: RequestHandler = (req, res) => {
  void runAction(
    req,
    res,
    '/admin/companies',
    async () => {
      const name = bodyString(req, 'name');
      await updateCompany(String(req.params.id), { name });
    },
    () => 'Entreprise renommée',
  );
};

export const attachRecruiterAction: RequestHandler = (req, res) => {
  const message = { text: 'Recruteur rattaché' };
  void runAction(
    req,
    res,
    '/admin/companies',
    async () => {
      const email = bodyString(req, 'email').toLowerCase();
      const companyId = String(req.params.id);
      const company = await CompanyModel.findById(companyId).lean().exec();

      if (!company) {
        throw new ApiError('NOT_FOUND', 'Entreprise introuvable');
      }

      const user = await UserModel.findOne({ email }).exec();

      if (!user) {
        throw new ApiError('NOT_FOUND', 'Aucun compte avec cet e-mail');
      }

      if (user.role !== 'recruiter') {
        throw new ApiError('FORBIDDEN', 'Ce compte n’est pas un recruteur');
      }

      await UserModel.updateOne({ _id: user._id }, { $set: { companyId: company._id } }).exec();
      await CompanyModel.updateOne({ _id: company._id }, { $addToSet: { recruiterIds: user._id } }).exec();
      message.text = `${user.fullName} rattaché à ${company.name}`;
    },
    () => message.text,
  );
};

export const listApplications: RequestHandler = async (req, res, next) => {
  try {
    const pageValue = Number.parseInt(typeof req.query.page === 'string' ? req.query.page : '1', 10);
    const current = Number.isInteger(pageValue) && pageValue > 0 ? pageValue : 1;
    const result = await paginate(ApplicationModel, {}, current, 30, { createdAt: -1 });
    const rows: ApplicationRow[] = result.items
      .map(toApplicationDto)
      .map((dto) => ({
        id: dto.id,
        offerTitle: dto.offerTitle,
        companyName: dto.companyName,
        studentFullName: dto.studentFullName,
        status: dto.status,
        createdAt: dto.createdAt.slice(0, 10),
      }));

    const options = viewOptions(req, res);
    res.send(applicationsPage(rows, current, result.total, options.csrf, options));
  } catch (error) {
    next(error);
  }
};
