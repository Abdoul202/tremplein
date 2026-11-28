import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../di/service_locator.dart';
import '../../features/applications/presentation/bloc/application_detail_bloc.dart';
import '../../features/applications/presentation/bloc/application_list_bloc.dart';
import '../../features/applications/presentation/cubit/apply_cubit.dart';
import '../../features/applications/presentation/screens/application_detail_screen.dart';
import '../../features/applications/presentation/screens/application_list_screen.dart';
import '../../features/applications/presentation/screens/apply_screen.dart';
import '../../features/auth/domain/entities/auth_user.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/coordinator/presentation/bloc/placement_bloc.dart';
import '../../features/coordinator/presentation/screens/placement_screen.dart';
import '../../features/offers/domain/entities/offer.dart';
import '../../features/offers/presentation/bloc/my_offers_bloc.dart';
import '../../features/offers/presentation/bloc/offer_list_bloc.dart';
import '../../features/offers/presentation/bloc/offer_list_event.dart';
import '../../features/offers/presentation/cubit/offer_detail_cubit.dart';
import '../../features/offers/presentation/cubit/offer_form_cubit.dart';
import '../../features/offers/presentation/screens/my_offers_screen.dart';
import '../../features/offers/presentation/screens/offer_detail_screen.dart';
import '../../features/offers/presentation/screens/offer_form_screen.dart';
import '../../features/offers/presentation/screens/offer_list_screen.dart';
import '../../features/recruiter/presentation/bloc/pipeline_bloc.dart';
import '../../features/recruiter/presentation/bloc/pipeline_board_bloc.dart';
import '../../features/recruiter/presentation/cubit/interview_cubit.dart';
import '../../features/recruiter/presentation/screens/pipeline_screen.dart';
import '../../features/upload/presentation/cubit/cv_upload_cubit.dart';
import '../theme/app_theme.dart';
import 'route_access.dart';
import 'splash_screen.dart';

class AuthRouterRefresh extends ChangeNotifier {
  AuthRouterRefresh(this._authBloc) {
    _subscription = _authBloc.stream.listen((_) => notifyListeners());
  }

  final AuthBloc _authBloc;
  StreamSubscription<AuthState>? _subscription;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }
}

class AppRouter {
  AppRouter({required AuthBloc authBloc, required AuthRouterRefresh refresh})
    : _authBloc = authBloc {
    router = GoRouter(
      initialLocation: '/splash',
      refreshListenable: refresh,
      redirect: _redirect,
      routes: [
        GoRoute(
          path: '/splash',
          builder: (context, state) => const SplashScreen(),
        ),
        GoRoute(
          path: '/login',
          builder: (context, state) => const LoginScreen(),
        ),
        GoRoute(
          path: '/register',
          builder: (context, state) => const RegisterScreen(),
        ),
        ShellRoute(
          builder: (context, state, child) =>
              _AppShell(location: state.matchedLocation, child: child),
          routes: [
            GoRoute(path: '/', redirect: (context, state) => '/offers'),
            GoRoute(
              path: '/offers',
              builder: (context, state) => BlocProvider<OfferListBloc>(
                create: (_) =>
                    getIt<OfferListBloc>()..add(const OfferListStarted()),
                child: const OfferListScreen(),
              ),
            ),
            GoRoute(
              path: '/offers/:id',
              builder: (context, state) => BlocProvider<OfferDetailCubit>(
                create: (_) => getIt<OfferDetailCubit>(),
                child: OfferDetailScreen(
                  offerId: state.pathParameters['id'] ?? '',
                ),
              ),
            ),
            GoRoute(
              path: '/applications',
              builder: (context, state) => BlocProvider<ApplicationListBloc>(
                create: (_) =>
                    getIt<ApplicationListBloc>()
                      ..add(const ApplicationListStarted()),
                child: const ApplicationListScreen(),
              ),
            ),
            GoRoute(
              path: '/applications/apply/:offerId',
              builder: (context, state) => MultiBlocProvider(
                providers: [
                  BlocProvider<ApplyCubit>(create: (_) => getIt<ApplyCubit>()),
                  BlocProvider<CvUploadCubit>(
                    create: (_) => getIt<CvUploadCubit>(),
                  ),
                ],
                child: ApplyScreen(
                  offerId: state.pathParameters['offerId'] ?? '',
                  offer: state.extra is Offer ? state.extra as Offer : null,
                ),
              ),
            ),
            GoRoute(
              path: '/applications/:id',
              builder: (context, state) => MultiBlocProvider(
                providers: [
                  BlocProvider<ApplicationDetailBloc>(
                    create: (_) => getIt<ApplicationDetailBloc>(),
                  ),
                  BlocProvider<InterviewCubit>(
                    create: (_) => getIt<InterviewCubit>(),
                  ),
                ],
                child: ApplicationDetailScreen(
                  applicationId: state.pathParameters['id'] ?? '',
                ),
              ),
            ),
            GoRoute(
              path: '/recruiter',
              builder: (context, state) => MultiBlocProvider(
                providers: [
                  BlocProvider<PipelineBloc>(
                    create: (_) =>
                        getIt<PipelineBloc>()..add(const PipelineStarted()),
                  ),
                  BlocProvider<PipelineBoardBloc>(
                    create: (_) => getIt<PipelineBoardBloc>(),
                  ),
                ],
                child: const PipelineScreen(),
              ),
            ),
            GoRoute(
              path: '/recruiter/offers',
              builder: (context, state) => BlocProvider<MyOffersBloc>(
                create: (_) =>
                    getIt<MyOffersBloc>()..add(const MyOffersStarted()),
                child: const MyOffersScreen(),
              ),
            ),
            GoRoute(
              path: '/recruiter/offers/new',
              builder: (context, state) => BlocProvider<OfferFormCubit>(
                create: (_) => getIt<OfferFormCubit>(),
                child: const OfferFormScreen(),
              ),
            ),
            GoRoute(
              path: '/coordinator',
              builder: (context, state) => BlocProvider<PlacementBloc>(
                create: (_) =>
                    getIt<PlacementBloc>()..add(const PlacementStarted()),
                child: const PlacementScreen(),
              ),
            ),
          ],
        ),
      ],
      errorBuilder: (context, state) => Scaffold(
        appBar: AppBar(title: const Text('Page introuvable')),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.explore_off_outlined, size: 48),
                const SizedBox(height: 16),
                const Text('Cette page n’existe pas.'),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => context.go('/offers'),
                  child: const Text('Voir les offres'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  final AuthBloc _authBloc;
  late final GoRouter router;

  String? _redirect(BuildContext context, GoRouterState state) {
    final authState = _authBloc.state;
    return RouteAccess.redirect(
      status: authState.status,
      role: authState.user?.role,
      location: state.matchedLocation,
    );
  }
}

class _AppShell extends StatelessWidget {
  const _AppShell({required this.child, required this.location});

  final Widget child;
  final String location;

  static bool _screenHasOwnBar(String location) {
    return RegExp(r'^/offers/[^/]+$').hasMatch(location) ||
        location.startsWith('/recruiter/offers');
  }

  String _titleFor(String location) {
    if (location.startsWith('/applications/apply')) {
      return 'Postuler';
    }
    if (location.startsWith('/applications')) {
      return 'Candidatures';
    }
    if (location.startsWith('/recruiter')) {
      return 'Pipeline';
    }
    if (location.startsWith('/coordinator')) {
      return 'Placements';
    }
    if (location.startsWith('/offers')) {
      return 'Offres';
    }
    return AppTheme.appTitle;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: _screenHasOwnBar(location)
          ? null
          : AppBar(
              title: Text(_titleFor(location)),
              actions: [
                BlocBuilder<AuthBloc, AuthState>(
                  builder: (context, state) {
                    final user = state.user;
                    if (user == null) {
                      return const SizedBox.shrink();
                    }
                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Center(child: Text(user.fullName)),
                    );
                  },
                ),
                IconButton(
                  tooltip: 'Se déconnecter',
                  icon: const Icon(Icons.logout),
                  onPressed: () =>
                      context.read<AuthBloc>().add(const AuthLogoutRequested()),
                ),
              ],
            ),
      body: child,
      bottomNavigationBar: BlocBuilder<AuthBloc, AuthState>(
        builder: (context, state) {
          final role = state.user?.role ?? UserRole.student;
          final destinations = RouteAccess.destinations(role);
          return NavigationBar(
            selectedIndex: RouteAccess.selectedIndex(location, role),
            destinations: [
              for (final destination in destinations)
                NavigationDestination(
                  icon: Icon(destination.icon),
                  label: destination.label,
                ),
            ],
            onDestinationSelected: (index) {
              context.go(destinations[index].path);
            },
          );
        },
      ),
    );
  }
}
