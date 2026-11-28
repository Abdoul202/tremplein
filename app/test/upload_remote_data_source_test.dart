import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:interntrack/features/upload/data/datasources/upload_remote_data_source.dart';
import 'package:interntrack/features/upload/domain/entities/picked_cv.dart';

import 'support/m4_test_data.dart';

class RecordingClient extends http.BaseClient {
  String? capturedUrl;
  String? capturedContentType;

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    capturedUrl = request.url.toString();
    capturedContentType = request.headers['Content-Type'];
    request.finalize().drain();
    return http.StreamedResponse(
      Stream<Uint8List>.value(Uint8List(0)),
      200,
      contentLength: 0,
    );
  }
}

void main() {
  test('uses the signed URL verbatim including its query parameters', () async {
    final client = RecordingClient();
    final dataSource = UploadRemoteDataSource(Dio(), client: client);
    const signedUrl =
        '/api/v1/uploads/cv/owner%2Ffile.pdf?expires=999&signature=deadbeef';
    final target = testSignedCvUpload(url: signedUrl);
    final bytes = Uint8List.fromList(<int>[1, 2, 3, 4]);

    await dataSource.uploadCv(target: target, bytes: bytes);

    expect(client.capturedUrl, endsWith(signedUrl));
    expect(client.capturedContentType, UploadLimits.contentType);
  });

  test('uses an absolute signed URL without rewriting it', () async {
    final client = RecordingClient();
    final dataSource = UploadRemoteDataSource(Dio(), client: client);
    const signedUrl = 'https://cdn.example.test/cv?expires=7&signature=abc';
    final target = testSignedCvUpload(url: signedUrl);

    await dataSource.uploadCv(
      target: target,
      bytes: Uint8List.fromList(<int>[1]),
    );

    expect(client.capturedUrl, signedUrl);
  });
}
