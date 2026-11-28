import type { ApplicationStatus } from './application.model';

export const APPLICATION_TRANSITIONS: Record<ApplicationStatus, readonly ApplicationStatus[]> = {
  applied: ['reviewing', 'interview', 'rejected'],
  reviewing: ['interview', 'offer', 'rejected'],
  interview: ['reviewing', 'offer', 'rejected'],
  offer: ['accepted', 'rejected', 'reviewing'],
  accepted: [],
  rejected: [],
};

export function canTransitionApplication(from: ApplicationStatus, to: ApplicationStatus): boolean {
  return APPLICATION_TRANSITIONS[from].includes(to);
}
