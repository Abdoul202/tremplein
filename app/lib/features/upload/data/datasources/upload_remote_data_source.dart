import 'dart:math';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:http/http.dart' as http;

import '../../../../core/config/app_config.dart';
import '../../domain/entities/picked_cv.dart';
import '../../domain/entities/signed_cv_upload.dart';
import '../exceptions/upload_exceptions.dart';
import '../models/signed_cv_upload_model.dart';

class UploadRemoteDataSource {
  UploadRemoteDataSource(this._dio, {http.Client? client})
    : _client = client ?? http.Client();

  static const int _chunkSize = 64 * 1024;

  final Dio _dio;
  final http.Client _client;

  Future<SignedCvUploadModel> signCv({
    required String fileName,
    required int size,
  }) async {
    final response = await _dio.post<Map<String, dynamic>>(
      '/uploads/cv/sign',
      data: <String, dynamic>{
        'fileName': fileName,
        'contentType': UploadLimits.contentType,
        'size': size,
      },
    );
    return SignedCvUploadModel.fromJson(
      response.data ?? const <String, dynamic>{},
    );
  }

  Future<void> uploadCv({
    required SignedCvUpload target,
    required Uint8List bytes,
    void Function(int done, int total)? onProgress,
  }) async {
    final request = http.StreamedRequest('PUT', _uploadUri(target.url));
    request.headers['Content-Type'] = UploadLimits.contentType;
    request.contentLength = bytes.length;

    final responseFuture = _client.send(request);
    for (var offset = 0; offset < bytes.length; offset += _chunkSize) {
      final end = min(offset + _chunkSize, bytes.length);
      request.sink.add(Uint8List.sublistView(bytes, offset, end));
      onProgress?.call(end, bytes.length);
    }
    await request.sink.close();

    final response = await responseFuture;
    final body = await response.stream.bytesToString();
    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw UploadHttpException(statusCode: response.statusCode, body: body);
    }
  }

  Uri _uploadUri(String url) {
    final parsed = Uri.parse(url);
    if (parsed.hasScheme) {
      return parsed;
    }
    final base = Uri.parse(AppConfig.apiUrl);
    return Uri.parse('${base.origin}$url');
  }
}
