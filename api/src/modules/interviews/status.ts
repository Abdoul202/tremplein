import type { InterviewStatus } from './interview.model';

export const INTERVIEW_TRANSITIONS: Record<InterviewStatus, readonly InterviewStatus[]> = {
  proposed: ['confirmed', 'declined', 'cancelled'],
  confirmed: ['cancelled'],
  declined: [],
  cancelled: [],
};

export type InterviewAction = 'confirmed' | 'declined' | 'cancelled';

export const INTERVIEW_ROLE_FOR_ACTION: Record<InterviewAction, 'student' | 'recruiter'> = {
  confirmed: 'student',
  declined: 'student',
  cancelled: 'recruiter',
};

export function canTransitionInterview(from: InterviewStatus, to: InterviewStatus): boolean {
  return INTERVIEW_TRANSITIONS[from].includes(to);
}
