import 'package:dio/dio.dart';

import '../../domain/entities/auth_user.dart';
import '../models/auth_user_model.dart';

class AuthRemoteDataSource {
  static const String _registerPath = '/auth/register';
  static const String _loginPath = '/auth/login';
  static const String _mePath = '/auth/me';
  static const String _logoutPath = '/auth/logout';

  final Dio _dio;

  const AuthRemoteDataSource(this._dio);

  Future<AuthSessionModel> register({
    required String fullName,
    required String email,
    required String password,
    required AccountType accountType,
    String? companyName,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _registerPath,
      data: <String, dynamic>{
        'fullName': fullName,
        'email': email,
        'password': password,
        'accountType': accountType.name,
        if (companyName != null && companyName.isNotEmpty)
          'companyName': companyName,
      },
    );
    return AuthSessionModel.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }

  Future<AuthSessionModel> login({
    required String email,
    required String password,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      _loginPath,
      data: <String, dynamic>{'email': email, 'password': password},
    );
    return AuthSessionModel.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }

  Future<AuthUserModel> me() async {
    final response = await _dio.get<Map<String, dynamic>>(_mePath);
    final data = response.data ?? const <String, dynamic>{};
    final user = data['user'];
    if (user is Map<String, dynamic>) {
      return AuthUserModel.fromJson(user);
    }
    return AuthUserModel.fromJson(Map<String, dynamic>.from(user as Map));
  }

  Future<void> logout({String? refreshToken}) async {
    await _dio.post<void>(
      _logoutPath,
      data: <String, dynamic>{
        if (refreshToken != null && refreshToken.isNotEmpty)
          'refreshToken': refreshToken,
      },
    );
  }
}
