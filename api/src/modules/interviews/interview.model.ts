import { model, Schema, Types } from 'mongoose';

export const INTERVIEW_MODES = ['remote', 'onsite'] as const;
export const INTERVIEW_STATUSES = ['proposed', 'confirmed', 'declined', 'cancelled'] as const;

export type InterviewMode = (typeof INTERVIEW_MODES)[number];
export type InterviewStatus = (typeof INTERVIEW_STATUSES)[number];

export interface Interview {
  _id: Types.ObjectId;
  applicationId: Types.ObjectId;
  companyId: Types.ObjectId;
  scheduledAt: Date;
  mode: InterviewMode;
  location?: string;
  note?: string;
  status: InterviewStatus;
  createdBy: Types.ObjectId;
  createdAt: Date;
  updatedAt: Date;
}

const interviewSchema = new Schema<Interview>(
  {
    applicationId: { type: Schema.Types.ObjectId, ref: 'Application', required: true },
    companyId: { type: Schema.Types.ObjectId, ref: 'Company', required: true },
    scheduledAt: { type: Date, required: true },
    mode: { type: String, enum: INTERVIEW_MODES, required: true },
    location: { type: String },
    note: { type: String },
    status: { type: String, enum: INTERVIEW_STATUSES, required: true, default: 'proposed' },
    createdBy: { type: Schema.Types.ObjectId, ref: 'User', required: true },
  },
  { timestamps: true },
);

interviewSchema.index({ applicationId: 1, status: 1 });
interviewSchema.index({ companyId: 1, scheduledAt: 1 });
interviewSchema.index(
  { applicationId: 1 },
  { unique: true, partialFilterExpression: { status: 'proposed' }, name: 'one_proposed_interview' },
);

export const InterviewModel = model<Interview>('Interview', interviewSchema);

export interface InterviewDto {
  id: string;
  applicationId: string;
  companyId: string;
  scheduledAt: string;
  mode: InterviewMode;
  location?: string;
  note?: string;
  status: InterviewStatus;
  createdBy: string;
  createdAt: string;
}

export function toInterviewDto(interview: Interview): InterviewDto {
  return {
    id: String(interview._id),
    applicationId: String(interview.applicationId),
    companyId: String(interview.companyId),
    scheduledAt: interview.scheduledAt.toISOString(),
    mode: interview.mode,
    ...(interview.location ? { location: interview.location } : {}),
    ...(interview.note ? { note: interview.note } : {}),
    status: interview.status,
    createdBy: String(interview.createdBy),
    createdAt: interview.createdAt.toISOString(),
  };
}
