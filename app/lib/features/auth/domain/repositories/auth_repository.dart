import '../../../../core/errors/failure.dart';
import '../entities/auth_user.dart';

abstract interface class AuthRepository {
  Future<Result<AuthUser?>> restoreSession();

  Future<Result<AuthUser>> login({
    required String email,
    required String password,
  });

  Future<Result<AuthUser>> register({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
    String? companyName,
  });

  Future<Result<void>> logout();

  Future<void> clearSession();
}
