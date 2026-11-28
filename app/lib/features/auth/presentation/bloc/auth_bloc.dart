import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required AuthRepository authRepository})
    : _repository = authRepository,
      super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<AuthLoginRequested>(_onLoginRequested);
    on<AuthRegisterRequested>(_onRegisterRequested);
    on<AuthLogoutRequested>(_onLogoutRequested);
    on<AuthSessionExpired>(_onSessionExpired);
  }

  final AuthRepository _repository;

  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) async {
    emit(state.copyWith(status: AppAuthStatus.loading, clearFailure: true));
    final result = await _repository.restoreSession();
    emit(
      result.fold(
        onSuccess: (user) => user == null
            ? state.copyWith(
                status: AppAuthStatus.unauthenticated,
                clearUser: true,
                clearFailure: true,
              )
            : state.copyWith(
                status: AppAuthStatus.authenticated,
                user: user,
                clearFailure: true,
              ),
        onFailure: (failure) => state.copyWith(
          status: AppAuthStatus.failure,
          clearUser: true,
          failure: failure,
        ),
      ),
    );
  }

  Future<void> _onLoginRequested(
    AuthLoginRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AppAuthStatus.loading, clearFailure: true));
    final result = await _repository.login(
      email: event.email,
      password: event.password,
    );
    emit(
      result.fold(
        onSuccess: (user) => state.copyWith(
          status: AppAuthStatus.authenticated,
          user: user,
          clearFailure: true,
        ),
        onFailure: (failure) => state.copyWith(
          status: AppAuthStatus.failure,
          clearUser: true,
          failure: failure,
        ),
      ),
    );
  }

  Future<void> _onRegisterRequested(
    AuthRegisterRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AppAuthStatus.loading, clearFailure: true));
    final result = await _repository.register(
      fullName: event.fullName,
      email: event.email,
      password: event.password,
      accountType: event.accountType,
      companyName: event.companyName,
    );
    emit(
      result.fold(
        onSuccess: (user) => state.copyWith(
          status: AppAuthStatus.authenticated,
          user: user,
          clearFailure: true,
        ),
        onFailure: (failure) => state.copyWith(
          status: AppAuthStatus.failure,
          clearUser: true,
          failure: failure,
        ),
      ),
    );
  }

  Future<void> _onLogoutRequested(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AppAuthStatus.loading, clearFailure: true));
    final result = await _repository.logout();
    emit(
      result.fold(
        onSuccess: (_) => state.copyWith(
          status: AppAuthStatus.unauthenticated,
          clearUser: true,
          clearFailure: true,
        ),
        onFailure: (failure) => state.copyWith(
          status: AppAuthStatus.failure,
          clearUser: true,
          failure: failure,
        ),
      ),
    );
  }

  Future<void> _onSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    await _repository.clearSession();
    emit(
      state.copyWith(
        status: AppAuthStatus.unauthenticated,
        clearUser: true,
        clearFailure: true,
      ),
    );
  }
}
