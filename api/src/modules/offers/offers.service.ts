import { Types, type FilterQuery, type SortOrder } from 'mongoose';
import type { AuthUser } from '../../shared/auth';
import { apiError } from '../../shared/errors';
import { escapeRegex, paginate, type Page } from '../../shared/pagination';
import { CompanyModel, type Company } from '../companies/company.model';
import { ApplicationModel } from '../applications/application.model';
import { OfferModel, toOfferDto, type Offer, type OfferDto } from './offer.model';

export interface ListOffersQuery {
  page: number;
  limit: number;
  field?: string;
  city?: string;
  status?: Offer['status'];
  durationMonths?: number;
  q?: string;
  mine?: '1' | 'true';
  sort: 'newest' | 'oldest' | 'createdAt' | '-createdAt';
}

export interface CreateOfferInput {
  title: string;
  field: string;
  city: string;
  durationMonths: number;
  description: string;
  companyId?: string;
}

export async function listOffers(query: ListOffersQuery, user: AuthUser): Promise<Page<OfferDto>> {
  const filter: FilterQuery<Offer> = {};

  if (query.field) {
    filter.field = new RegExp(`^${escapeRegex(query.field)}$`, 'i');
  }
  if (query.city) {
    filter.city = new RegExp(`^${escapeRegex(query.city)}$`, 'i');
  }
  if (query.status) {
    filter.status = query.status;
  }
  if (query.durationMonths !== undefined) {
    filter.durationMonths = query.durationMonths;
  }
  if (query.mine && user.role === 'recruiter') {
    if (!user.companyId) {
      throw apiError('FORBIDDEN', 'Recruiter must belong to a company');
    }
    filter.companyId = new Types.ObjectId(user.companyId);
  }
  if (query.q) {
    const pattern = new RegExp(escapeRegex(query.q), 'i');
    filter.$or = [{ title: pattern }, { description: pattern }, { companyName: pattern }];
  }

  const sort: Record<string, SortOrder> =
    query.sort === 'oldest' || query.sort === 'createdAt' ? { createdAt: 1 } : { createdAt: -1 };
  const result = await paginate(OfferModel, filter, query.page, query.limit, sort);

  return { ...result, items: result.items.map(toOfferDto) };
}

export async function getOffer(id: string): Promise<OfferDto> {
  const offer = await OfferModel.findById(id).lean().exec();

  if (!offer) {
    throw apiError('NOT_FOUND', 'Offer not found');
  }

  return toOfferDto(offer as unknown as Offer);
}

export async function createOffer(input: CreateOfferInput, user: AuthUser): Promise<OfferDto> {
  let companyId: string;

  if (user.role === 'recruiter') {
    if (!user.companyId) {
      throw apiError('FORBIDDEN', 'Recruiter must belong to a company');
    }
    companyId = user.companyId;
  } else if (input.companyId) {
    companyId = input.companyId;
  } else {
    throw apiError('VALIDATION_ERROR', 'companyId is required for coordinators', {
      fieldErrors: { companyId: ['Required'] },
    });
  }

  const company = await CompanyModel.findById(companyId).lean().exec();

  if (!company) {
    throw apiError('NOT_FOUND', 'Company not found');
  }

  const offer = await OfferModel.create({
    companyId: new Types.ObjectId(companyId),
    companyName: (company as unknown as Company).name,
    title: input.title,
    field: input.field,
    city: input.city,
    durationMonths: input.durationMonths,
    description: input.description,
    status: 'published',
    createdBy: new Types.ObjectId(user.id),
  });

  return toOfferDto(offer);
}

export interface UpdateOfferInput {
  title?: string;
  field?: string;
  city?: string;
  durationMonths?: number;
  description?: string;
  status?: Offer['status'];
}

async function findOffer(id: string): Promise<Offer> {
  const offer = await OfferModel.findById(id).lean().exec();

  if (!offer) {
    throw apiError('NOT_FOUND', 'Offer not found');
  }

  return offer as unknown as Offer;
}

function assertOfferOwner(user: AuthUser, offer: Offer): void {
  const isCoordinator = user.role === 'coordinator';
  const isOwnerRecruiter = user.role === 'recruiter' && user.companyId === String(offer.companyId);

  if (!isCoordinator && !isOwnerRecruiter) {
    throw apiError('FORBIDDEN', 'You do not own this offer');
  }
}

function assertRecruiterStatusGate(user: AuthUser, offer: Offer, nextStatus?: Offer['status']): void {
  if (user.role !== 'recruiter' || nextStatus === undefined) {
    return;
  }

  const canClose = nextStatus === 'closed' && (offer.status === 'published' || offer.status === 'validated');

  if (!canClose) {
    throw apiError('FORBIDDEN', 'Recruiters can only close a published or validated offer');
  }
}

export async function updateOffer(
  id: string,
  input: UpdateOfferInput,
  user: AuthUser,
): Promise<OfferDto> {
  const offer = await findOffer(id);
  assertOfferOwner(user, offer);
  assertRecruiterStatusGate(user, offer, input.status);

  const updates: Partial<Offer> = {};
  if (input.title !== undefined) {
    updates.title = input.title;
    await ApplicationModel.updateMany(
      { offerId: offer._id },
      { $set: { offerTitle: input.title } },
    ).exec();
  }
  if (input.field !== undefined) {
    updates.field = input.field;
  }
  if (input.city !== undefined) {
    updates.city = input.city;
  }
  if (input.durationMonths !== undefined) {
    updates.durationMonths = input.durationMonths;
  }
  if (input.description !== undefined) {
    updates.description = input.description;
  }
  if (input.status !== undefined) {
    updates.status = input.status;
  }

  const updated = await OfferModel.findByIdAndUpdate(id, { $set: updates }, { new: true, runValidators: true })
    .lean()
    .exec();

  if (!updated) {
    throw apiError('NOT_FOUND', 'Offer not found');
  }

  return toOfferDto(updated as unknown as Offer);
}

export async function deleteOffer(id: string, user: AuthUser): Promise<void> {
  const offer = await findOffer(id);
  assertOfferOwner(user, offer);

  const applications = await ApplicationModel.countDocuments({ offerId: offer._id }).exec();

  if (applications > 0) {
    throw apiError('CONFLICT', 'Cannot delete an offer with applications');
  }

  await OfferModel.deleteOne({ _id: offer._id }).exec();
}

export async function validateOffer(id: string): Promise<OfferDto> {
  const offer = await findOffer(id);

  if (offer.status === 'validated' || offer.status === 'closed') {
    throw apiError('CONFLICT', 'Offer cannot be validated from its current status');
  }

  const updated = await OfferModel.findOneAndUpdate(
    { _id: offer._id, status: { $in: ['draft', 'published'] } },
    { $set: { status: 'validated' } },
    { new: true },
  )
    .lean()
    .exec();

  if (!updated) {
    throw apiError('CONFLICT', 'Offer cannot be validated from its current status');
  }

  return toOfferDto(updated as unknown as Offer);
}
