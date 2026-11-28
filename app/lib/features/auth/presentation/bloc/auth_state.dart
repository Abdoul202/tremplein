import 'package:equatable/equatable.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/auth_user.dart';

enum AppAuthStatus {
  unknown,
  loading,
  authenticated,
  unauthenticated,
  failure;

  bool get isAuthenticated => this == AppAuthStatus.authenticated;
}

class AuthState extends Equatable {
  const AuthState({
    this.status = AppAuthStatus.unknown,
    this.user,
    this.failure,
  });

  final AppAuthStatus status;
  final AuthUser? user;
  final Failure? failure;

  AuthState copyWith({
    AppAuthStatus? status,
    AuthUser? user,
    bool clearUser = false,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: clearUser ? null : (user ?? this.user),
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, user, failure];
}
