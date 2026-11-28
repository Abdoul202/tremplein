import 'dart:convert';

import 'package:dio/dio.dart';

import '../errors/failure.dart';

class FailureMapper {
  const FailureMapper._();

  static Failure fromDioException(DioException error) {
    final status = error.response?.statusCode;
    final body = _responseBody(error.response?.data);
    final fieldErrors = _fieldErrors(body['details']);
    final code = body['code']?.toString();

    switch (error.type) {
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.transformTimeout:
        return const NetworkFailure(
          message: 'Le serveur met trop de temps à répondre.',
        );
      case DioExceptionType.connectionError:
      case DioExceptionType.cancel:
        return const NetworkFailure();
      case DioExceptionType.badCertificate:
        return const NetworkFailure(message: 'Connexion sécurisée impossible.');
      case DioExceptionType.unknown:
        if (status == null) {
          return const NetworkFailure();
        }
        break;
      case DioExceptionType.badResponse:
        break;
    }

    if (status == 401) {
      return const UnauthorizedFailure();
    }
    if (status == 403) {
      return const ForbiddenFailure();
    }
    if (status == 404) {
      return const NotFoundFailure();
    }
    if (status == 409) {
      return const ConflictFailure();
    }
    if (status == 422) {
      return ValidationFailure(fieldErrors: fieldErrors);
    }
    if (status == 429) {
      return const ServerFailure(
        message: 'Trop de requêtes, veuillez réessayer plus tard.',
      );
    }
    return ServerFailure(
      message: _message(status),
      statusCode: status,
      code: code,
      fieldErrors: fieldErrors,
    );
  }

  static Failure fromHttpResponse({
    required int statusCode,
    required Object? body,
  }) {
    final parsed = _responseBody(body);
    final fieldErrors = _fieldErrors(parsed['details']);
    final code = parsed['code']?.toString();

    switch (statusCode) {
      case 401:
        return const UnauthorizedFailure();
      case 403:
        return const ForbiddenFailure(
          message: 'Lien de téléversement invalide ou expiré.',
        );
      case 404:
        return const NotFoundFailure();
      case 409:
        return const ConflictFailure();
      case 413:
        return ServerFailure(
          message: 'Le CV dépasse la taille maximale de 5 Mo.',
          statusCode: statusCode,
          code: code ?? 'PAYLOAD_TOO_LARGE',
        );
      case 415:
        return ServerFailure(
          message: 'Seuls les fichiers PDF sont acceptés.',
          statusCode: statusCode,
          code: code ?? 'UNSUPPORTED_MEDIA_TYPE',
        );
      case 422:
        return ValidationFailure(fieldErrors: fieldErrors);
      case 429:
        return const ServerFailure(
          message: 'Trop de requêtes, veuillez réessayer plus tard.',
        );
    }
    return ServerFailure(
      message: _message(statusCode),
      statusCode: statusCode,
      code: code,
      fieldErrors: fieldErrors,
    );
  }

  static Failure fromError(Object error) {
    if (error is DioException) {
      return fromDioException(error);
    }
    return const UnknownFailure();
  }

  static Map<String, dynamic> _responseBody(Object? data) {
    final decoded = data is String && data.isNotEmpty ? _decode(data) : data;
    if (decoded is! Map) {
      return const <String, dynamic>{};
    }
    final error = decoded['error'];
    if (error is Map) {
      return Map<String, dynamic>.from(error);
    }
    return Map<String, dynamic>.from(decoded);
  }

  static Object? _decode(String data) {
    try {
      return jsonDecode(data);
    } catch (_) {
      return null;
    }
  }

  static Map<String, String> _fieldErrors(Object? details) {
    if (details is! Map) {
      return const <String, String>{};
    }
    final fields = details['fieldErrors'];
    if (fields is! Map) {
      return const <String, String>{};
    }
    final result = <String, String>{};
    for (final entry in fields.entries) {
      final value = entry.value;
      final message = value is List && value.isNotEmpty
          ? value.first.toString()
          : value?.toString() ?? '';
      if (message.isNotEmpty) {
        result[entry.key.toString()] = message;
      }
    }
    return result;
  }

  static String _message(int? status) {
    if (status != null && status >= 500) {
      return 'Une erreur est survenue, veuillez réessayer.';
    }
    return 'La requête n’a pas pu être traitée.';
  }
}
