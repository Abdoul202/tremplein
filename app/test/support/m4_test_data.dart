import 'dart:typed_data';

import 'package:interntrack/features/upload/domain/entities/picked_cv.dart';
import 'package:interntrack/features/upload/domain/entities/signed_cv_upload.dart';

PickedCv testPickedCv({
  String name = 'cv.pdf',
  int size = 4,
  Uint8List? bytes,
}) {
  return PickedCv(
    name: name,
    bytes: bytes ?? Uint8List.fromList(List<int>.filled(size, 1)),
    size: size,
  );
}

SignedCvUpload testSignedCvUpload({
  String url = '/api/v1/uploads/cv/key?expires=123&signature=abc',
  String key = 'key',
}) {
  return SignedCvUpload(
    url: url,
    key: key,
    status: 'pending',
    expiresAt: DateTime.parse('2026-01-15T10:15:00.000Z'),
  );
}
