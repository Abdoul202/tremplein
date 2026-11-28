import 'dart:async';

import 'package:dio/dio.dart';

import '../config/app_config.dart';
import '../errors/failure.dart';
import '../storage/token_storage.dart';

class ApiClient {
  final TokenStorage _tokenStorage;

  late final Dio dio;
  late final Dio _refreshDio;

  Completer<String?>? _refreshCompleter;
  void Function()? onUnauthorized;

  ApiClient({required TokenStorage tokenStorage})
    : _tokenStorage = tokenStorage {
    dio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
        headers: const <String, dynamic>{
          'Content-Type': 'application/json',
          'Accept': 'application/json',
        },
      ),
    );
    _refreshDio = Dio(
      BaseOptions(
        baseUrl: AppConfig.apiUrl,
        connectTimeout: AppConfig.connectTimeout,
        receiveTimeout: AppConfig.receiveTimeout,
      ),
    );
    dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: _attachToken,
        onError: _retryWithFreshToken,
      ),
    );
  }

  Future<void> _attachToken(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await _tokenStorage.readAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } catch (_) {
      options.headers.remove('Authorization');
    }
    handler.next(options);
  }

  Future<void> _retryWithFreshToken(
    DioException error,
    ErrorInterceptorHandler handler,
  ) async {
    final request = error.requestOptions;
    final isAuthEndpoint = request.path.contains('/auth/');
    final alreadyRetried = request.extra['retried'] == true;

    if (error.response?.statusCode != 401 || isAuthEndpoint || alreadyRetried) {
      handler.next(error);
      return;
    }

    final accessToken = await _refreshToken();
    if (accessToken == null) {
      handler.next(error);
      return;
    }

    request.headers['Authorization'] = 'Bearer $accessToken';
    request.extra['retried'] = true;
    try {
      handler.resolve(await dio.fetch<dynamic>(request));
    } on DioException catch (retryError) {
      handler.next(retryError);
    }
  }

  Future<String?> _refreshToken() async {
    final inFlight = _refreshCompleter;
    if (inFlight != null) {
      return inFlight.future;
    }

    final completer = Completer<String?>();
    _refreshCompleter = completer;

    try {
      final refreshToken = await _tokenStorage.readRefreshToken();
      if (refreshToken == null || refreshToken.isEmpty) {
        throw const UnauthorizedFailure();
      }
      final response = await _refreshDio.post<Map<String, dynamic>>(
        '/auth/refresh',
        data: <String, dynamic>{'refreshToken': refreshToken},
      );
      final data = response.data;
      final access = data?['accessToken'] as String?;
      final refresh = data?['refreshToken'] as String?;
      if (access == null ||
          access.isEmpty ||
          refresh == null ||
          refresh.isEmpty) {
        throw const UnauthorizedFailure();
      }
      await _tokenStorage.saveTokens(
        accessToken: access,
        refreshToken: refresh,
      );
      completer.complete(access);
      return access;
    } catch (_) {
      await _tokenStorage.clearTokens();
      completer.complete(null);
      onUnauthorized?.call();
      return null;
    } finally {
      _refreshCompleter = null;
    }
  }

  Future<void> logout({String? refreshToken}) async {
    await dio.post<void>(
      '/auth/logout',
      data: <String, dynamic>{
        if (refreshToken?.isNotEmpty ?? false) 'refreshToken': refreshToken,
      },
    );
    await _tokenStorage.clearTokens();
  }
}
