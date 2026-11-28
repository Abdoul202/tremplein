import { Types, type FilterQuery } from 'mongoose';
import { apiError, isDuplicateKeyError } from '../../shared/errors';
import { escapeRegex, paginate, type Page } from '../../shared/pagination';
import { OfferModel } from '../offers/offer.model';
import { ApplicationModel } from '../applications/application.model';
import { CompanyModel, toCompanyDto, type Company, type CompanyDto } from './company.model';

export interface ListCompaniesQuery {
  page: number;
  limit: number;
  city?: string;
  q?: string;
}

export interface CreateCompanyInput {
  name: string;
  city?: string;
  description?: string;
}

export async function listCompanies(query: ListCompaniesQuery): Promise<Page<CompanyDto>> {
  const filter: FilterQuery<Company> = {};

  if (query.city) {
    filter.city = new RegExp(`^${escapeRegex(query.city)}$`, 'i');
  }
  if (query.q) {
    const pattern = new RegExp(escapeRegex(query.q), 'i');
    filter.$or = [{ name: pattern }, { description: pattern }];
  }

  const result = await paginate(CompanyModel, filter, query.page, query.limit);
  return { ...result, items: result.items.map(toCompanyDto) };
}

export async function getCompany(id: string): Promise<CompanyDto> {
  const company = await CompanyModel.findById(id).lean().exec();

  if (!company) {
    throw apiError('NOT_FOUND', 'Company not found');
  }

  return toCompanyDto(company as unknown as Company);
}

export async function createCompany(input: CreateCompanyInput, coordinatorId: string): Promise<CompanyDto> {
  try {
    const company = await CompanyModel.create({
      name: input.name,
      city: input.city,
      description: input.description,
      recruiterIds: [],
      createdBy: new Types.ObjectId(coordinatorId),
    });
    return toCompanyDto(company);
  } catch (error) {
    if (isDuplicateKeyError(error)) {
      throw apiError('CONFLICT', 'Company name is already used');
    }
    throw error;
  }
}

export interface UpdateCompanyInput {
  name?: string;
  city?: string;
  description?: string;
}

export async function updateCompany(id: string, input: UpdateCompanyInput): Promise<CompanyDto> {
  const updates: Partial<Company> = {};
  if (input.name !== undefined) {
    updates.name = input.name;
  }
  if (input.city !== undefined) {
    updates.city = input.city;
  }
  if (input.description !== undefined) {
    updates.description = input.description;
  }

  try {
    const company = await CompanyModel.findByIdAndUpdate(id, { $set: updates }, { new: true, runValidators: true })
      .lean()
      .exec();

    if (!company) {
      throw apiError('NOT_FOUND', 'Company not found');
    }

    if (input.name !== undefined) {
      await OfferModel.updateMany({ companyId: company._id }, { $set: { companyName: input.name } }).exec();
      await ApplicationModel.updateMany({ companyId: company._id }, { $set: { companyName: input.name } }).exec();
    }

    return toCompanyDto(company as unknown as Company);
  } catch (error) {
    if (isDuplicateKeyError(error)) {
      throw apiError('CONFLICT', 'Company name is already used');
    }
    throw error;
  }
}
