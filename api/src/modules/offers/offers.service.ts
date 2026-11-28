import { Types, type FilterQuery, type SortOrder } from 'mongoose';
import type { AuthUser } from '../../shared/auth';
import { apiError } from '../../shared/errors';
import { escapeRegex, paginate, type Page } from '../../shared/pagination';
import { CompanyModel, type Company } from '../companies/company.model';
import { OfferModel, toOfferDto, type Offer, type OfferDto } from './offer.model';

export interface ListOffersQuery {
  page: number;
  limit: number;
  field?: string;
  city?: string;
  status?: Offer['status'];
  q?: string;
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

export async function listOffers(query: ListOffersQuery): Promise<Page<OfferDto>> {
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
