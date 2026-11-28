import { Types, type FilterQuery } from 'mongoose';
import type { AuthUser } from '../../shared/auth';
import { apiError, isDuplicateKeyError } from '../../shared/errors';
import { paginate, type Page } from '../../shared/pagination';
import { OfferModel } from '../offers/offer.model';
import { UploadModel } from '../uploads/upload.model';
import { UserModel } from '../users/user.model';
import {
  ApplicationModel,
  toApplicationDto,
  type Application,
  type ApplicationDto,
  type ApplicationStatus,
} from './application.model';
import { canReadApplication, isCompanyRecruiter } from './authorization';
import { canTransitionApplication } from './status';

export interface ListApplicationsQuery {
  page: number;
  limit: number;
  status?: ApplicationStatus;
}

export interface CreateApplicationInput {
  offerId: string;
  cvUrl?: string;
  cvKey?: string;
  coverLetter?: string;
}

async function resolveCvUrl(input: CreateApplicationInput, user: AuthUser): Promise<string> {
  if (input.cvUrl && !input.cvKey) {
    return input.cvUrl;
  }

  if (input.cvKey && !input.cvUrl) {
    const upload = await UploadModel.findOne({
      key: input.cvKey,
      ownerId: new Types.ObjectId(user.id),
      status: 'completed',
      mime: 'application/pdf',
    })
      .lean()
      .exec();

    if (!upload) {
      throw apiError('FORBIDDEN', 'A completed CV upload owned by the student is required');
    }

    return `/api/v1/uploads/cv/${input.cvKey}`;
  }

  throw apiError('VALIDATION_ERROR', 'Provide exactly one of cvUrl or cvKey');
}

export async function findApplication(id: string): Promise<Application> {
  const application = await ApplicationModel.findById(id).lean().exec();

  if (!application) {
    throw apiError('NOT_FOUND', 'Application not found');
  }

  return application as unknown as Application;
}

export async function findApplicationForUser(id: string, user: AuthUser): Promise<Application> {
  const application = await findApplication(id);

  if (!canReadApplication(user, application)) {
    throw apiError('FORBIDDEN', 'You cannot access this application');
  }

  return application;
}

export async function createApplication(input: CreateApplicationInput, user: AuthUser): Promise<ApplicationDto> {
  const cvUrl = await resolveCvUrl(input, user);
  const offer = await OfferModel.findById(input.offerId).lean().exec();

  if (!offer) {
    throw apiError('NOT_FOUND', 'Offer not found');
  }

  if (offer.status !== 'published' && offer.status !== 'validated') {
    throw apiError('VALIDATION_ERROR', 'Offer is not open for applications');
  }

  const existing = await ApplicationModel.exists({
    offerId: new Types.ObjectId(input.offerId),
    studentId: new Types.ObjectId(user.id),
  });

  if (existing) {
    throw apiError('CONFLICT', 'You already applied to this offer');
  }

  const student = await UserModel.findById(user.id).lean().exec();

  if (!student) {
    throw apiError('UNAUTHORIZED', 'Account not found');
  }

  try {
    const application = await ApplicationModel.create({
      offerId: new Types.ObjectId(input.offerId),
      companyId: offer.companyId,
      studentId: new Types.ObjectId(user.id),
      offerTitle: offer.title,
      companyName: offer.companyName,
      studentFullName: (student as unknown as { fullName: string }).fullName,
      cvUrl,
      cvKey: input.cvKey,
      coverLetter: input.coverLetter,
      status: 'applied',
    });
    return toApplicationDto(application);
  } catch (error) {
    if (isDuplicateKeyError(error)) {
      throw apiError('CONFLICT', 'You already applied to this offer');
    }
    throw error;
  }
}

async function list(filter: FilterQuery<Application>, query: ListApplicationsQuery): Promise<Page<ApplicationDto>> {
  if (query.status) {
    filter.status = query.status;
  }

  const result = await paginate(ApplicationModel, filter, query.page, query.limit);
  return { ...result, items: result.items.map(toApplicationDto) };
}

export async function listMine(user: AuthUser, query: ListApplicationsQuery): Promise<Page<ApplicationDto>> {
  return list({ studentId: new Types.ObjectId(user.id) }, query);
}

export async function listCompany(user: AuthUser, query: ListApplicationsQuery): Promise<Page<ApplicationDto>> {
  if (!user.companyId) {
    throw apiError('FORBIDDEN', 'Recruiter must belong to a company');
  }

  return list({ companyId: new Types.ObjectId(user.companyId) }, query);
}

export async function getApplication(id: string, user: AuthUser): Promise<ApplicationDto> {
  return toApplicationDto(await findApplicationForUser(id, user));
}

export async function setStatus(
  id: string,
  nextStatus: ApplicationStatus,
  user: AuthUser,
): Promise<ApplicationDto> {
  const application = await findApplication(id);

  if (!isCompanyRecruiter(user, String(application.companyId))) {
    throw apiError('FORBIDDEN', 'Only the recruiter of this company can change the application status');
  }

  if (!canTransitionApplication(application.status, nextStatus)) {
    throw apiError('VALIDATION_ERROR', 'Invalid application status transition', {
      from: application.status,
      to: nextStatus,
    });
  }

  if (nextStatus === 'accepted') {
    const otherAccepted = await ApplicationModel.exists({
      offerId: application.offerId,
      status: 'accepted',
      _id: { $ne: application._id },
    });

    if (otherAccepted) {
      throw apiError('CONFLICT', 'Another application is already accepted for this offer');
    }
  }

  try {
    const updated = await ApplicationModel.findOneAndUpdate(
      { _id: application._id, status: application.status },
      { $set: { status: nextStatus } },
      { new: true, runValidators: true },
    )
      .lean()
      .exec();

    if (!updated) {
      throw apiError('CONFLICT', 'Application status changed concurrently');
    }

    return toApplicationDto(updated as unknown as Application);
  } catch (error) {
    if (isDuplicateKeyError(error)) {
      throw apiError('CONFLICT', 'Another application is already accepted for this offer');
    }
    throw error;
  }
}

export async function setStatusFromInterview(applicationId: string, target: ApplicationStatus): Promise<void> {
  const application = await ApplicationModel.findById(applicationId).lean().exec();

  if (!application || !canTransitionApplication(application.status, target)) {
    return;
  }

  await ApplicationModel.updateOne(
    { _id: application._id, status: application.status },
    { $set: { status: target } },
  ).exec();
}
