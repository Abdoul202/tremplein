import '../../domain/entities/signed_cv_upload.dart';

class SignedCvUploadModel extends SignedCvUpload {
  const SignedCvUploadModel({
    required super.url,
    required super.key,
    required super.status,
    required super.expiresAt,
  });

  factory SignedCvUploadModel.fromJson(Map<String, dynamic> json) {
    return SignedCvUploadModel(
      url: _text(json['url']),
      key: _text(json['key']),
      status: _text(json['status']),
      expiresAt:
          DateTime.tryParse(_text(json['expiresAt'])) ??
          DateTime.fromMillisecondsSinceEpoch(0),
    );
  }

  static String _text(Object? value) => value?.toString() ?? '';
}
