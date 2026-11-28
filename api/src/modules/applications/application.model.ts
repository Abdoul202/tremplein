import { model, Schema, Types } from 'mongoose';

export const APPLICATION_STATUSES = ['applied', 'reviewing', 'interview', 'offer', 'accepted', 'rejected'] as const;

export type ApplicationStatus = (typeof APPLICATION_STATUSES)[number];

export interface Application {
  _id: Types.ObjectId;
  offerId: Types.ObjectId;
  companyId: Types.ObjectId;
  studentId: Types.ObjectId;
  offerTitle: string;
  companyName: string;
  studentFullName: string;
  cvUrl: string;
  cvKey?: string;
  coverLetter?: string;
  status: ApplicationStatus;
  createdAt: Date;
  updatedAt: Date;
}

const applicationSchema = new Schema<Application>(
  {
    offerId: { type: Schema.Types.ObjectId, ref: 'Offer', required: true },
    companyId: { type: Schema.Types.ObjectId, ref: 'Company', required: true },
    studentId: { type: Schema.Types.ObjectId, ref: 'User', required: true },
    offerTitle: { type: String, required: true },
    companyName: { type: String, required: true },
    studentFullName: { type: String, required: true },
    cvUrl: { type: String, required: true },
    cvKey: { type: String },
    coverLetter: { type: String },
    status: { type: String, enum: APPLICATION_STATUSES, required: true, default: 'applied' },
  },
  { timestamps: true },
);

applicationSchema.index({ offerId: 1, studentId: 1 }, { unique: true });
applicationSchema.index({ studentId: 1, createdAt: -1 });
applicationSchema.index({ companyId: 1, status: 1 });
applicationSchema.index({ offerId: 1, status: 1 });
applicationSchema.index(
  { offerId: 1 },
  { unique: true, partialFilterExpression: { status: 'accepted' }, name: 'one_accepted_per_offer' },
);

export const ApplicationModel = model<Application>('Application', applicationSchema);

export interface ApplicationDto {
  id: string;
  offerId: string;
  companyId: string;
  studentId: string;
  offerTitle: string;
  companyName: string;
  studentFullName: string;
  cvUrl: string;
  cvKey?: string;
  coverLetter?: string;
  status: ApplicationStatus;
  createdAt: string;
  updatedAt: string;
}

export function toApplicationDto(application: Application): ApplicationDto {
  return {
    id: String(application._id),
    offerId: String(application.offerId),
    companyId: String(application.companyId),
    studentId: String(application.studentId),
    offerTitle: application.offerTitle,
    companyName: application.companyName,
    studentFullName: application.studentFullName,
    cvUrl: application.cvUrl,
    ...(application.cvKey ? { cvKey: application.cvKey } : {}),
    ...(application.coverLetter ? { coverLetter: application.coverLetter } : {}),
    status: application.status,
    createdAt: application.createdAt.toISOString(),
    updatedAt: application.updatedAt.toISOString(),
  };
}
