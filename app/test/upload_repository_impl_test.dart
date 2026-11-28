import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/upload/data/datasources/cv_file_picker_data_source.dart';
import 'package:interntrack/features/upload/data/datasources/upload_remote_data_source.dart';
import 'package:interntrack/features/upload/data/exceptions/upload_exceptions.dart';
import 'package:interntrack/features/upload/data/repositories/upload_repository_impl.dart';
import 'package:interntrack/features/upload/domain/entities/picked_cv.dart';
import 'package:interntrack/features/upload/domain/entities/signed_cv_upload.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m4_test_data.dart';

class MockCvFilePickerDataSource extends Mock
    implements CvFilePickerDataSource {}

class MockUploadRemoteDataSource extends Mock
    implements UploadRemoteDataSource {}

void main() {
  late MockCvFilePickerDataSource picker;
  late MockUploadRemoteDataSource remote;
  late UploadRepositoryImpl repository;

  setUp(() {
    picker = MockCvFilePickerDataSource();
    remote = MockUploadRemoteDataSource();
    repository = UploadRepositoryImpl(
      pickerDataSource: picker,
      remoteDataSource: remote,
    );
  });

  test('rejects a picked non-PDF file before signing', () async {
    final wrongType = testPickedCv(name: 'cv.png');
    when(() => picker.pickCv()).thenAnswer((_) async => wrongType);

    final result = await repository.pickCv();

    expect(result, isA<FailureResult<PickedCv>>());
    final failure = (result as FailureResult<PickedCv>).failure;
    expect(failure, isA<ValidationFailure>());
    expect(failure.message, 'Seuls les fichiers PDF sont acceptés.');
  });

  test('rejects a picked file larger than 5 MB before signing', () async {
    final oversized = testPickedCv(
      size: UploadLimits.maxBytes + 1,
      bytes: Uint8List.fromList(<int>[0x25, 0x50, 0x44, 0x46, 0x2D]),
    );
    when(() => picker.pickCv()).thenAnswer((_) async => oversized);

    final result = await repository.pickCv();

    expect(result, isA<FailureResult<PickedCv>>());
    final failure = (result as FailureResult<PickedCv>).failure;
    expect(failure, isA<ValidationFailure>());
    expect(failure.message, 'Le CV ne doit pas dépasser 5 Mo.');
  });

  test('maps a 422 signed PUT response to field errors', () async {
    final picked = testPickedCv();
    final signed = testSignedCvUpload();
    when(() => remote.uploadCv(target: signed, bytes: picked.bytes)).thenThrow(
      UploadHttpException(
        statusCode: 422,
        body:
            '{"error":{"code":"VALIDATION_ERROR","details":{"fieldErrors":{"cvKey":["Clé de CV invalide"]}}}}',
      ),
    );

    final result = await repository.uploadCv(target: signed, file: picked);

    expect(result, isA<FailureResult<SignedCvUpload>>());
    final failure = (result as FailureResult<SignedCvUpload>).failure;
    expect(failure, isA<ValidationFailure>());
    expect(
      (failure as ValidationFailure).fieldErrors['cvKey'],
      'Clé de CV invalide',
    );
  });

  test('maps a 403 signed PUT response to a forbidden failure', () async {
    final picked = testPickedCv();
    final signed = testSignedCvUpload();
    when(() => remote.uploadCv(target: signed, bytes: picked.bytes)).thenThrow(
      UploadHttpException(
        statusCode: 403,
        body: '{"error":{"code":"FORBIDDEN"}}',
      ),
    );

    final result = await repository.uploadCv(target: signed, file: picked);

    expect(result, isA<FailureResult<SignedCvUpload>>());
    expect(
      (result as FailureResult<SignedCvUpload>).failure,
      isA<ForbiddenFailure>(),
    );
  });
}
