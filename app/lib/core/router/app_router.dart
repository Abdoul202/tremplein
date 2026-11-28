import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../di/service_locator.dart';
import '../../features/auth/presentation/bloc/auth_bloc.dart';
import '../../features/auth/presentation/bloc/auth_event.dart';
import '../../features/auth/presentation/bloc/auth_state.dart';
import '../../features/auth/presentation/screens/login_screen.dart';
import '../../features/auth/presentation/screens/register_screen.dart';
import '../../features/offers/presentation/bloc/offer_list_bloc.dart';
import '../../features/offers/presentation/bloc/offer_list_event.dart';
import '../../features/offers/presentation/cubit/offer_detail_cubit.dart';
import '../../features/offers/presentation/screens/offer_detail_screen.dart';
import '../../features/offers/presentation/screens/offer_list_screen.dart';
import '../theme/app_theme.dart';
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
          builder: (context, state, child) => _AppShell(child: child),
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
    final status = _authBloc.state.status;
    final location = state.matchedLocation;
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
    return null;
  }
}

class _AppShell extends StatelessWidget {
  const _AppShell({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(AppTheme.appTitle),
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
      bottomNavigationBar: NavigationBar(
        selectedIndex: 0,
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.work_outline),
            selectedIcon: Icon(Icons.work),
            label: 'Offres',
          ),
        ],
        onDestinationSelected: (index) {
          if (index == 0) {
            context.go('/offers');
          }
        },
      ),
    );
  }
}
