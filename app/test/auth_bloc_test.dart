import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/auth/domain/entities/auth_user.dart';
import 'package:interntrack/features/auth/domain/repositories/auth_repository.dart';
import 'package:interntrack/features/auth/presentation/bloc/auth_bloc.dart';
import 'package:interntrack/features/auth/presentation/bloc/auth_event.dart';
import 'package:interntrack/features/auth/presentation/bloc/auth_state.dart';
import 'package:mocktail/mocktail.dart';

import 'support/test_data.dart';

class MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late MockAuthRepository repository;

  setUp(() {
    repository = MockAuthRepository();
  });

  blocTest<AuthBloc, AuthState>(
    'restores an authenticated session',
    build: () {
      when(
        () => repository.restoreSession(),
      ).thenAnswer((_) async => Success<AuthUser?>(testUser()));
      return AuthBloc(authRepository: repository);
    },
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [
      const AuthState(status: AppAuthStatus.loading),
      AuthState(status: AppAuthStatus.authenticated, user: testUser()),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'restores an unauthenticated session',
    build: () {
      when(
        () => repository.restoreSession(),
      ).thenAnswer((_) async => const Success<AuthUser?>(null));
      return AuthBloc(authRepository: repository);
    },
    act: (bloc) => bloc.add(const AuthStarted()),
    expect: () => [
      const AuthState(status: AppAuthStatus.loading),
      const AuthState(status: AppAuthStatus.unauthenticated),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'logs in with valid credentials',
    build: () {
      when(
        () => repository.login(
          email: 'student@interntrack.local',
          password: 'Demo12345!',
        ),
      ).thenAnswer((_) async => Success<AuthUser>(testUser()));
      return AuthBloc(authRepository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthLoginRequested(
        email: 'student@interntrack.local',
        password: 'Demo12345!',
      ),
    ),
    expect: () => [
      const AuthState(status: AppAuthStatus.loading),
      AuthState(status: AppAuthStatus.authenticated, user: testUser()),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'keeps server field errors on login failure',
    build: () {
      final failure = ValidationFailure(
        fieldErrors: const <String, String>{
          'email': 'Adresse e-mail invalide.',
        },
      );
      when(
        () => repository.login(email: 'bad@email', password: 'Demo12345!'),
      ).thenAnswer((_) async => FailureResult<AuthUser>(failure));
      return AuthBloc(authRepository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthLoginRequested(email: 'bad@email', password: 'Demo12345!'),
    ),
    expect: () => [
      const AuthState(status: AppAuthStatus.loading),
      AuthState(
        status: AppAuthStatus.failure,
        failure: const ValidationFailure(
          fieldErrors: <String, String>{'email': 'Adresse e-mail invalide.'},
        ),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'maps a registration conflict to a failure state',
    build: () {
      when(
        () => repository.register(
          fullName: 'Camille Dupont',
          email: 'student@interntrack.local',
          password: 'Demo12345!',
          accountType: AccountType.student,
        ),
      ).thenAnswer(
        (_) async => const FailureResult<AuthUser>(ConflictFailure()),
      );
      return AuthBloc(authRepository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthRegisterRequested(
        fullName: 'Camille Dupont',
        email: 'student@interntrack.local',
        password: 'Demo12345!',
      ),
    ),
    expect: () => [
      const AuthState(status: AppAuthStatus.loading),
      const AuthState(
        status: AppAuthStatus.failure,
        failure: ConflictFailure(),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'registers a recruiter with a company name',
    build: () {
      const recruiter = AuthUser(
        id: 'user-2',
        email: 'recruiter@interntrack.local',
        fullName: 'Recruteur Nova',
        role: UserRole.recruiter,
        companyId: 'company-9',
      );
      when(
        () => repository.register(
          fullName: 'Recruteur Nova',
          email: 'recruiter@interntrack.local',
          password: 'Demo12345!',
          accountType: AccountType.recruiter,
          companyName: 'Nova Studio',
        ),
      ).thenAnswer((_) async => Success<AuthUser>(recruiter));
      return AuthBloc(authRepository: repository);
    },
    act: (bloc) => bloc.add(
      const AuthRegisterRequested(
        fullName: 'Recruteur Nova',
        email: 'recruiter@interntrack.local',
        password: 'Demo12345!',
        accountType: AccountType.recruiter,
        companyName: 'Nova Studio',
      ),
    ),
    expect: () => [
      const AuthState(status: AppAuthStatus.loading),
      const AuthState(
        status: AppAuthStatus.authenticated,
        user: AuthUser(
          id: 'user-2',
          email: 'recruiter@interntrack.local',
          fullName: 'Recruteur Nova',
          role: UserRole.recruiter,
          companyId: 'company-9',
        ),
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'clears the session when the token refresh fails',
    build: () {
      when(() => repository.clearSession()).thenAnswer((_) async {});
      return AuthBloc(authRepository: repository);
    },
    act: (bloc) => bloc.add(const AuthSessionExpired()),
    expect: () => [const AuthState(status: AppAuthStatus.unauthenticated)],
    verify: (_) {
      verify(() => repository.clearSession()).called(1);
    },
  );
}
