import { model, Schema, Types } from 'mongoose';

export const OFFER_STATUSES = ['draft', 'published', 'validated', 'closed'] as const;

export type OfferStatus = (typeof OFFER_STATUSES)[number];

export interface Offer {
  _id: Types.ObjectId;
  companyId: Types.ObjectId;
  companyName: string;
  title: string;
  field: string;
  city: string;
  durationMonths: number;
  description: string;
  status: OfferStatus;
  createdBy: Types.ObjectId;
  createdAt: Date;
  updatedAt: Date;
}

const offerSchema = new Schema<Offer>(
  {
    companyId: { type: Schema.Types.ObjectId, ref: 'Company', required: true },
    companyName: { type: String, required: true },
    title: { type: String, required: true, trim: true },
    field: { type: String, required: true, trim: true },
    city: { type: String, required: true, trim: true },
    durationMonths: { type: Number, required: true },
    description: { type: String, required: true },
    status: { type: String, enum: OFFER_STATUSES, required: true, default: 'published' },
    createdBy: { type: Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true },
);

offerSchema.index({ field: 1, city: 1, status: 1 });
offerSchema.index({ durationMonths: 1 });
offerSchema.index({ createdAt: -1 });
offerSchema.index({ companyId: 1, status: 1 });
offerSchema.index({ title: 'text', description: 'text', companyName: 'text' });

export const OfferModel = model<Offer>('Offer', offerSchema);

export interface OfferDto {
  id: string;
  companyId: string;
  companyName: string;
  title: string;
  field: string;
  city: string;
  durationMonths: number;
  description: string;
  status: OfferStatus;
  createdBy: string;
  createdAt: string;
}

export function toOfferDto(offer: Offer): OfferDto {
  return {
    id: String(offer._id),
    companyId: String(offer.companyId),
    companyName: offer.companyName,
    title: offer.title,
    field: offer.field,
    city: offer.city,
    durationMonths: offer.durationMonths,
    description: offer.description,
    status: offer.status,
    createdBy: String(offer.createdBy),
    createdAt: offer.createdAt.toISOString(),
  };
}
