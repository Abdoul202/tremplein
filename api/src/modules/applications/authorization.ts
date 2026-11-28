import type { AuthUser } from '../../shared/auth';
import type { Application } from './application.model';

export function canReadApplication(user: AuthUser, application: Application): boolean {
  if (user.role === 'coordinator') {
    return true;
  }
  if (user.role === 'student') {
    return user.id === String(application.studentId);
  }
  return user.role === 'recruiter' && user.companyId === String(application.companyId);
}

export function isCompanyRecruiter(user: AuthUser, companyId: string): boolean {
  return user.role === 'recruiter' && user.companyId === companyId;
}

export function isOwnerStudent(user: AuthUser, studentId: string): boolean {
  return user.role === 'student' && user.id === studentId;
}
