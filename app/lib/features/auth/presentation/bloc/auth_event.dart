import 'package:equatable/equatable.dart';

import '../../domain/entities/auth_user.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => const <Object?>[];
}

final class AuthStarted extends AuthEvent {
  const AuthStarted();
}

final class AuthLoginRequested extends AuthEvent {
  const AuthLoginRequested({required this.email, required this.password});

  final String email;
  final String password;

  @override
  List<Object?> get props => [email, password];
}

final class AuthRegisterRequested extends AuthEvent {
  const AuthRegisterRequested({
    required this.fullName,
    required this.email,
    required this.password,
    this.accountType = AccountType.student,
    this.companyName,
  });

  final String fullName;
  final String email;
  final String password;
  final AccountType accountType;
  final String? companyName;

  @override
  List<Object?> get props => [
    fullName,
    email,
    password,
    accountType,
    companyName,
  ];
}

final class AuthLogoutRequested extends AuthEvent {
  const AuthLogoutRequested();
}

final class AuthSessionExpired extends AuthEvent {
  const AuthSessionExpired();
}
