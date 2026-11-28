import { Types } from 'mongoose';
import { apiError, isDuplicateKeyError } from '../../shared/errors';
import { hashPassword, verifyPassword } from '../../shared/password';
import { hashToken, issueTokens, tokenExpiration, verifyRefresh, type TokenPair } from '../../shared/token';
import { escapeRegex } from '../../shared/pagination';
import { CompanyModel, type Company } from '../companies/company.model';
import { RefreshSessionModel } from './refreshSession.model';
import { toUserDto, UserModel, type User, type UserDto } from '../users/user.model';

export interface RegisterInput {
  email: string;
  password: string;
  fullName: string;
  accountType: 'student' | 'recruiter';
  companyName?: string;
}

export interface LoginInput {
  email: string;
  password: string;
}

export interface AuthResult extends TokenPair {
  user: UserDto;
}

async function createSession(userId: string, refreshToken: string): Promise<void> {
  await RefreshSessionModel.create({
    userId: new Types.ObjectId(userId),
    tokenHash: hashToken(refreshToken),
    expiresAt: tokenExpiration(refreshToken),
  });
}

export async function register(input: RegisterInput): Promise<AuthResult> {
  const email = input.email.toLowerCase();
  const existing = await UserModel.exists({ email });

  if (existing) {
    throw apiError('CONFLICT', 'Email is already registered');
  }

  if (input.accountType === 'recruiter') {
    const namePattern = new RegExp(`^${escapeRegex(input.companyName ?? '')}$`, 'i');
    const companyTaken = await CompanyModel.exists({ name: namePattern });

    if (companyTaken) {
      throw apiError('CONFLICT', 'A company with this name already exists; ask the coordinator to attach you to it');
    }
  }

  let user: User;
  try {
    user = await UserModel.create({
      email,
      passwordHash: await hashPassword(input.password),
      fullName: input.fullName,
      role: input.accountType,
      tokenVersion: 0,
    });
  } catch (error) {
    if (isDuplicateKeyError(error)) {
      throw apiError('CONFLICT', 'Email is already registered');
    }
    throw error;
  }

  if (input.accountType === 'recruiter') {
    let company: Company;
    try {
      company = await CompanyModel.create({
        name: input.companyName,
        recruiterIds: [user._id],
        createdBy: user._id,
      });
    } catch (error) {
      if (isDuplicateKeyError(error)) {
        throw apiError('CONFLICT', 'A company with this name already exists; ask the coordinator to attach you to it');
      }
      throw error;
    }

    await UserModel.updateOne({ _id: user._id }, { $set: { companyId: company._id } }).exec();
    user.companyId = company._id;
  }

  const tokens = issueTokens({ id: String(user._id), role: user.role, tokenVersion: user.tokenVersion });
  await createSession(String(user._id), tokens.refreshToken);

  return { user: toUserDto(user), ...tokens };
}

export async function login(input: LoginInput): Promise<AuthResult> {
  const user = await UserModel.findOne({ email: input.email.toLowerCase() }).exec();

  if (!user || !(await verifyPassword(user.passwordHash, input.password))) {
    throw apiError('UNAUTHORIZED', 'Invalid email or password');
  }

  const tokens = issueTokens({ id: String(user._id), role: user.role, tokenVersion: user.tokenVersion });
  await createSession(String(user._id), tokens.refreshToken);

  return { user: toUserDto(user), ...tokens };
}

export async function refresh(refreshToken: string): Promise<AuthResult> {
  const payload = verifyRefresh(refreshToken);
  const tokenHash = hashToken(refreshToken);
  const now = new Date();
  const session = await RefreshSessionModel.findOne({ tokenHash }).lean().exec();

  if (!session || session.revokedAt !== undefined || session.expiresAt.getTime() <= now.getTime()) {
    throw apiError('UNAUTHORIZED', 'Invalid or expired refresh token');
  }

  const claimed = await RefreshSessionModel.findOneAndUpdate(
    { _id: session._id, revokedAt: null, expiresAt: { $gt: now } },
    { $set: { revokedAt: now } },
    { new: true },
  )
    .lean()
    .exec();

  if (!claimed) {
    throw apiError('UNAUTHORIZED', 'Refresh token has already been rotated or revoked');
  }

  const user = await UserModel.findById(payload.sub).lean().exec();

  if (!user) {
    throw apiError('UNAUTHORIZED', 'Invalid refresh token');
  }

  const tokens = issueTokens({ id: String(user._id), role: user.role, tokenVersion: user.tokenVersion });
  await createSession(String(user._id), tokens.refreshToken);

  return { user: toUserDto(user as unknown as User), ...tokens };
}

export async function logout(userId: string, refreshToken?: string): Promise<void> {
  const filter = refreshToken
    ? { userId: new Types.ObjectId(userId), tokenHash: hashToken(refreshToken), revokedAt: null }
    : { userId: new Types.ObjectId(userId), revokedAt: null };

  await RefreshSessionModel.updateMany(filter, { $set: { revokedAt: new Date() } }).exec();
}

export async function getMe(userId: string): Promise<UserDto> {
  const user = await UserModel.findById(userId).lean().exec();

  if (!user) {
    throw apiError('UNAUTHORIZED', 'Account not found');
  }

  return toUserDto(user as unknown as User);
}
