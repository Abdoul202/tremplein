import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/router/route_access.dart';
import 'package:interntrack/features/auth/domain/entities/auth_user.dart';
import 'package:interntrack/features/auth/presentation/bloc/auth_state.dart';

void main() {
  test('shows only destinations allowed for each role', () {
    expect(
      RouteAccess.destinations(UserRole.student).map((item) => item.path),
      ['/offers', '/applications'],
    );
    expect(
      RouteAccess.destinations(UserRole.recruiter).map((item) => item.path),
      ['/offers', '/recruiter'],
    );
    expect(
      RouteAccess.destinations(UserRole.coordinator).map((item) => item.path),
      ['/offers', '/coordinator'],
    );
  });

  test('rejects role-specific routes for other roles', () {
    expect(RouteAccess.canAccess('/applications', UserRole.student), isTrue);
    expect(RouteAccess.canAccess('/applications', UserRole.recruiter), isFalse);
    expect(RouteAccess.canAccess('/recruiter', UserRole.recruiter), isTrue);
    expect(RouteAccess.canAccess('/recruiter', UserRole.coordinator), isFalse);
    expect(RouteAccess.canAccess('/coordinator', UserRole.coordinator), isTrue);
    expect(
      RouteAccess.canAccess('/applications/app-1', UserRole.recruiter),
      isTrue,
    );
    expect(
      RouteAccess.canAccess('/applications/apply/offer-1', UserRole.student),
      isTrue,
    );
  });

  test('redirects authenticated users away from forbidden routes', () {
    expect(
      RouteAccess.redirect(
        status: AppAuthStatus.authenticated,
        role: UserRole.recruiter,
        location: '/applications',
      ),
      '/offers',
    );
    expect(
      RouteAccess.redirect(
        status: AppAuthStatus.authenticated,
        role: UserRole.student,
        location: '/applications',
      ),
      isNull,
    );
    expect(
      RouteAccess.redirect(
        status: AppAuthStatus.failure,
        role: null,
        location: '/offers',
      ),
      '/login',
    );
  });
}
