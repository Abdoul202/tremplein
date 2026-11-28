import { model, Schema, Types } from 'mongoose';

export const UPLOAD_STATUSES = ['pending', 'completed'] as const;

export type UploadStatus = (typeof UPLOAD_STATUSES)[number];

export interface Upload {
  _id: Types.ObjectId;
  key: string;
  ownerId: Types.ObjectId;
  mime: string;
  size: number;
  status: UploadStatus;
  expiresAt: Date;
  data?: Buffer;
  createdAt: Date;
  updatedAt: Date;
}

const uploadSchema = new Schema<Upload>(
  {
    key: { type: String, required: true, unique: true },
    ownerId: { type: Schema.Types.ObjectId, ref: 'User', required: true },
    mime: { type: String, required: true },
    size: { type: Number, required: true },
    status: { type: String, enum: UPLOAD_STATUSES, required: true, default: 'pending' },
    expiresAt: { type: Date, required: true },
    data: { type: Buffer },
  },
  { timestamps: true },
);

uploadSchema.index({ ownerId: 1, status: 1 });

export const UploadModel = model<Upload>('Upload', uploadSchema);

export interface UploadDto {
  key: string;
  status: UploadStatus;
  expiresAt: string;
}

export function toUploadDto(upload: Upload): UploadDto {
  return {
    key: upload.key,
    status: upload.status,
    expiresAt: upload.expiresAt.toISOString(),
  };
}
