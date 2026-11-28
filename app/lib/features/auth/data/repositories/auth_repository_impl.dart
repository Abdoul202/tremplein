import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_client.dart';
import '../../../../core/network/api_exception_mapper.dart';
import '../../../../core/storage/token_storage.dart';
import '../../domain/entities/auth_user.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_data_source.dart';

export '../../domain/entities/auth_user.dart' show AccountType;

class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required TokenStorage tokenStorage,
    required ApiClient apiClient,
  }) : _remote = remoteDataSource,
       _tokens = tokenStorage,
       _apiClient = apiClient;

  final AuthRemoteDataSource _remote;
  final TokenStorage _tokens;
  final ApiClient _apiClient;

  @override
  Future<Result<AuthUser?>> restoreSession() async {
    try {
      final accessToken = await _tokens.readAccessToken();
      if (accessToken == null || accessToken.isEmpty) {
        return const Success<AuthUser?>(null);
      }
      final user = await _remote.me();
      return Success<AuthUser?>(user);
    } catch (error) {
      final failure = FailureMapper.fromError(error);
      if (failure is UnauthorizedFailure) {
        await clearSession();
        return const Success<AuthUser?>(null);
      }
      return FailureResult<AuthUser?>(failure);
    }
  }

  @override
  Future<Result<AuthUser>> login({
    required String email,
    required String password,
  }) async {
    try {
      final session = await _remote.login(email: email, password: password);
      await _tokens.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      return Success<AuthUser>(session.user);
    } catch (error) {
      return FailureResult<AuthUser>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<AuthUser>> register({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
    String? companyName,
  }) async {
    try {
      final session = await _remote.register(
        fullName: fullName,
        email: email,
        password: password,
        accountType: accountType,
        companyName: companyName,
      );
      await _tokens.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );
      return Success<AuthUser>(session.user);
    } catch (error) {
      return FailureResult<AuthUser>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<void>> logout() async {
    try {
      final refreshToken = await _tokens.readRefreshToken();
      await _apiClient.logout(refreshToken: refreshToken);
      await _tokens.clearTokens();
      return const Success<void>(null);
    } catch (error) {
      await _tokens.clearTokens();
      return FailureResult<void>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<void> clearSession() => _tokens.clearTokens();
}
