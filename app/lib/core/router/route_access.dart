import 'package:flutter/material.dart';

import '../../features/auth/domain/entities/auth_user.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';

enum AppDestination {
  offers('/offers', 'Offres', Icons.work_outline),
  applications('/applications', 'Candidatures', Icons.description_outlined),
  recruiter('/recruiter', 'Pipeline', Icons.people_outline),
  coordinator('/coordinator', 'Placements', Icons.bar_chart_outlined);

  const AppDestination(this.path, this.label, this.icon);

  final String path;
  final String label;
  final IconData icon;
}

class RouteAccess {
  const RouteAccess._();

  static List<AppDestination> destinations(UserRole role) {
    return switch (role) {
      UserRole.student => const [
        AppDestination.offers,
        AppDestination.applications,
      ],
      UserRole.recruiter => const [
        AppDestination.offers,
        AppDestination.recruiter,
      ],
      UserRole.coordinator => const [
        AppDestination.offers,
        AppDestination.coordinator,
      ],
    };
  }

  static bool canAccess(String location, UserRole role) {
    if (location.startsWith('/applications/apply')) {
      return role == UserRole.student;
    }
    if (location.startsWith('/applications')) {
      return role == UserRole.student ||
          RegExp(r'^/applications/[^/]+$').hasMatch(location);
    }
    if (location.startsWith('/recruiter')) {
      return role == UserRole.recruiter;
    }
    if (location.startsWith('/coordinator')) {
      return role == UserRole.coordinator;
    }
    return true;
  }

  static int selectedIndex(String location, UserRole role) {
    final items = destinations(role);
    for (var index = 0; index < items.length; index++) {
      final path = items[index].path;
      if (location == path || location.startsWith('$path/')) {
        return index;
      }
    }
    return 0;
  }

  static String? redirect({
    required AppAuthStatus status,
    required UserRole? role,
    required String location,
  }) {
    final isAuthRoute = location == '/login' || location == '/register';

    if (status == AppAuthStatus.unknown) {
      return location == '/splash' ? null : '/splash';
    }
    if (!status.isAuthenticated) {
      return isAuthRoute ? null : '/login';
    }
    if (location == '/splash' || location == '/' || isAuthRoute) {
      return '/offers';
    }
    if (role != null && !canAccess(location, role)) {
      return '/offers';
    }
    return null;
  }
}
