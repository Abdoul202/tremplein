import { Types } from 'mongoose';
import type { AuthUser } from '../../shared/auth';
import { apiError, isDuplicateKeyError } from '../../shared/errors';
import { paginate, type Page } from '../../shared/pagination';
import { findApplicationForUser, setStatusFromInterview } from '../applications/applications.service';
import { isCompanyRecruiter, isOwnerStudent } from '../applications/authorization';
import {
  InterviewModel,
  toInterviewDto,
  type Interview,
  type InterviewDto,
  type InterviewMode,
} from './interview.model';
import { canTransitionInterview, INTERVIEW_ROLE_FOR_ACTION, type InterviewAction } from './status';

export interface ListInterviewsQuery {
  page: number;
  limit: number;
}

export interface CreateInterviewInput {
  scheduledAt: Date;
  mode: InterviewMode;
  location?: string;
  note?: string;
}

export async function listForApplication(
  applicationId: string,
  user: AuthUser,
  query: ListInterviewsQuery,
): Promise<Page<InterviewDto>> {
  const application = await findApplicationForUser(applicationId, user);
  const result = await paginate(InterviewModel, { applicationId: application._id }, query.page, query.limit, {
    scheduledAt: 1,
  });

  return { ...result, items: result.items.map(toInterviewDto) };
}

export async function createInterview(
  applicationId: string,
  input: CreateInterviewInput,
  user: AuthUser,
): Promise<InterviewDto> {
  const application = await findApplicationForUser(applicationId, user);

  if (!isCompanyRecruiter(user, String(application.companyId))) {
    throw apiError('FORBIDDEN', 'Only the recruiter of this company can schedule interviews');
  }

  if (input.scheduledAt.getTime() <= Date.now()) {
    throw apiError('VALIDATION_ERROR', 'scheduledAt must be in the future', {
      fieldErrors: { scheduledAt: ['Must be in the future'] },
    });
  }

  const proposed = await InterviewModel.exists({ applicationId: application._id, status: 'proposed' });

  if (proposed) {
    throw apiError('CONFLICT', 'A proposed interview already exists for this application');
  }

  try {
    const interview = await InterviewModel.create({
      applicationId: application._id,
      companyId: application.companyId,
      scheduledAt: input.scheduledAt,
      mode: input.mode,
      location: input.location,
      note: input.note,
      status: 'proposed',
      createdBy: new Types.ObjectId(user.id),
    });

    await setStatusFromInterview(applicationId, 'interview');
    return toInterviewDto(interview);
  } catch (error) {
    if (isDuplicateKeyError(error)) {
      throw apiError('CONFLICT', 'A proposed interview already exists for this application');
    }
    throw error;
  }
}

export async function updateInterview(
  id: string,
  nextStatus: InterviewAction,
  user: AuthUser,
): Promise<InterviewDto> {
  const interview = await InterviewModel.findById(id).lean().exec();

  if (!interview) {
    throw apiError('NOT_FOUND', 'Interview not found');
  }

  const application = await findApplicationForUser(String(interview.applicationId), user);

  if (!canTransitionInterview(interview.status, nextStatus)) {
    throw apiError('VALIDATION_ERROR', 'Invalid interview status transition', {
      from: interview.status,
      to: nextStatus,
    });
  }

  const requiredRole = INTERVIEW_ROLE_FOR_ACTION[nextStatus];
  const allowed =
    requiredRole === 'student'
      ? isOwnerStudent(user, String(application.studentId))
      : isCompanyRecruiter(user, String(application.companyId));

  if (!allowed) {
    throw apiError('FORBIDDEN', `Only the application owner ${requiredRole} can perform this action`);
  }

  try {
    const updated = await InterviewModel.findOneAndUpdate(
      { _id: interview._id, status: interview.status },
      { $set: { status: nextStatus } },
      { new: true, runValidators: true },
    )
      .lean()
      .exec();

    if (!updated) {
      throw apiError('CONFLICT', 'Interview status changed concurrently');
    }

    await setStatusFromInterview(
      String(interview.applicationId),
      nextStatus === 'confirmed' ? 'interview' : 'reviewing',
    );

    return toInterviewDto(updated as unknown as Interview);
  } catch (error) {
    if (isDuplicateKeyError(error)) {
      throw apiError('CONFLICT', 'A proposed interview already exists for this application');
    }
    throw error;
  }
}
