import { model, Schema, Types } from 'mongoose';

export const ROLES = ['student', 'recruiter', 'coordinator'] as const;

export type Role = (typeof ROLES)[number];

export function isRole(value: unknown): value is Role {
  return typeof value === 'string' && ROLES.includes(value as Role);
}

export interface User {
  _id: Types.ObjectId;
  email: string;
  passwordHash: string;
  role: Role;
  fullName: string;
  companyId?: Types.ObjectId;
  tokenVersion: number;
  createdAt: Date;
  updatedAt: Date;
}

const userSchema = new Schema<User>(
  {
    email: { type: String, required: true, lowercase: true, trim: true },
    passwordHash: { type: String, required: true },
    role: { type: String, enum: ROLES, required: true },
    fullName: { type: String, required: true, trim: true },
    companyId: { type: Schema.Types.ObjectId, ref: 'Company' },
    tokenVersion: { type: Number, required: true, default: 0 },
  },
  { timestamps: true },
);

userSchema.index({ email: 1 }, { unique: true });
userSchema.index({ role: 1 });

export const UserModel = model<User>('User', userSchema);

export interface UserDto {
  id: string;
  email: string;
  fullName: string;
  role: Role;
  companyId?: string;
  createdAt: string;
}

export function toUserDto(user: User): UserDto {
  return {
    id: String(user._id),
    email: user.email,
    fullName: user.fullName,
    role: user.role,
    ...(user.companyId ? { companyId: String(user.companyId) } : {}),
    createdAt: user.createdAt.toISOString(),
  };
}
