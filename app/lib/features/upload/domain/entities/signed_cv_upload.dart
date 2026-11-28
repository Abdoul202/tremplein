import 'package:equatable/equatable.dart';

class SignedCvUpload extends Equatable {
  const SignedCvUpload({
    required this.url,
    required this.key,
    required this.status,
    required this.expiresAt,
  });

  final String url;
  final String key;
  final String status;
  final DateTime expiresAt;

  @override
  List<Object?> get props => [url, key, status, expiresAt];
}
