import 'package:equatable/equatable.dart';

sealed class Failure extends Equatable {
  const Failure();

  String get message;

  @override
  List<Object?> get props => [message];
}

final class NetworkFailure extends Failure {
  const NetworkFailure({this.message = 'Impossible de joindre le serveur.'});

  @override
  final String message;
}

final class UnauthorizedFailure extends Failure {
  const UnauthorizedFailure({
    this.message = 'Session expirée, veuillez vous reconnecter.',
  });

  @override
  final String message;
}

final class ForbiddenFailure extends Failure {
  const ForbiddenFailure({this.message = 'Accès refusé.'});

  @override
  final String message;
}

final class NotFoundFailure extends Failure {
  const NotFoundFailure({this.message = 'Ressource introuvable.'});

  @override
  final String message;
}

final class ConflictFailure extends Failure {
  const ConflictFailure({this.message = 'Cette ressource existe déjà.'});

  @override
  final String message;
}

final class ValidationFailure extends Failure {
  const ValidationFailure({
    this.message = 'Veuillez corriger les champs indiqués.',
    this.fieldErrors = const <String, String>{},
  });

  @override
  final String message;

  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [message, fieldErrors];
}

final class ServerFailure extends Failure {
  const ServerFailure({
    this.message = 'Une erreur est survenue, veuillez réessayer.',
    this.statusCode,
    this.code,
    this.fieldErrors = const <String, String>{},
  });

  @override
  final String message;

  final int? statusCode;
  final String? code;
  final Map<String, String> fieldErrors;

  @override
  List<Object?> get props => [message, statusCode, code, fieldErrors];
}

final class CacheFailure extends Failure {
  const CacheFailure({this.message = 'Données locales indisponibles.'});

  @override
  final String message;
}

final class UnknownFailure extends Failure {
  const UnknownFailure({this.message = 'Une erreur inattendue est survenue.'});

  @override
  final String message;
}

sealed class Result<T> extends Equatable {
  const Result();

  R fold<R>({
    required R Function(T value) onSuccess,
    required R Function(Failure failure) onFailure,
  }) {
    final result = this;
    if (result is Success<T>) {
      return onSuccess(result.value);
    }
    if (result is FailureResult<T>) {
      return onFailure(result.failure);
    }
    throw StateError('Résultat non pris en charge');
  }
}

final class Success<T> extends Result<T> {
  const Success(this.value);

  final T value;

  @override
  List<Object?> get props => [value];
}

final class FailureResult<T> extends Result<T> {
  const FailureResult(this.failure);

  final Failure failure;

  @override
  List<Object?> get props => [failure];
}
