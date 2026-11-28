import { model, Schema, Types } from 'mongoose';

export interface Company {
  _id: Types.ObjectId;
  name: string;
  city?: string;
  description?: string;
  recruiterIds: Types.ObjectId[];
  createdBy: Types.ObjectId;
  createdAt: Date;
  updatedAt: Date;
}

const companySchema = new Schema<Company>(
  {
    name: { type: String, required: true, trim: true },
    city: { type: String, trim: true },
    description: { type: String, trim: true },
    recruiterIds: [{ type: Schema.Types.ObjectId, ref: 'User' }],
    createdBy: { type: Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true },
);

companySchema.index({ name: 1 }, { unique: true });
companySchema.index({ city: 1 });
companySchema.index({ createdAt: -1 });

export const CompanyModel = model<Company>('Company', companySchema);

export interface CompanyDto {
  id: string;
  name: string;
  city?: string;
  description?: string;
  recruiterIds: string[];
  createdAt: string;
}

export function toCompanyDto(company: Company): CompanyDto {
  return {
    id: String(company._id),
    name: company.name,
    ...(company.city ? { city: company.city } : {}),
    ...(company.description ? { description: company.description } : {}),
    recruiterIds: company.recruiterIds.map((id) => String(id)),
    createdAt: company.createdAt.toISOString(),
  };
}
