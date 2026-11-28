import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'core/di/service_locator.dart';
import 'core/router/app_router.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/presentation/bloc/auth_bloc.dart';
import 'features/auth/presentation/bloc/auth_event.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await configureDependencies();

  final authBloc = getIt<AuthBloc>();
  authBloc.add(const AuthStarted());

  final refresh = AuthRouterRefresh(authBloc);
  final appRouter = AppRouter(authBloc: authBloc, refresh: refresh);

  runApp(
    BlocProvider.value(
      value: authBloc,
      child: InternTrackApp(router: appRouter.router),
    ),
  );
}

class InternTrackApp extends StatelessWidget {
  const InternTrackApp({required this.router, super.key});

  final GoRouter router;

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: AppTheme.appTitle,
      locale: AppTheme.locale,
      theme: AppTheme.light,
      darkTheme: AppTheme.dark,
      themeMode: ThemeMode.system,
      debugShowCheckedModeBanner: false,
      routerConfig: router,
    );
  }
}
