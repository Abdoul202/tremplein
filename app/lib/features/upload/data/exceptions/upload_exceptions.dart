class CvPickCancelled implements Exception {
  const CvPickCancelled();
}

class CvInvalidFileException implements Exception {
  const CvInvalidFileException(this.message);

  final String message;
}

class UploadHttpException implements Exception {
  const UploadHttpException({required this.statusCode, required this.body});

  final int statusCode;
  final String body;
}
