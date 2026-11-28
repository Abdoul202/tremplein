import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/applications/data/datasources/applications_remote_data_source.dart';
import 'package:interntrack/features/applications/data/repositories/applications_repository_impl.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m3_test_data.dart';

class MockApplicationsRemoteDataSource extends Mock
    implements ApplicationsRemoteDataSource {}

void main() {
  late MockApplicationsRemoteDataSource remote;
  late Directory tempDirectory;

  setUp(() async {
    remote = MockApplicationsRemoteDataSource();
    tempDirectory = await Directory.systemTemp.createTemp('interntrack-cv');
  });

  tearDown(() async {
    await tempDirectory.delete(recursive: true);
  });

  test('downloads the CV bytes and writes them to a temporary file', () async {
    const bytes = <int>[0x25, 0x50, 0x44, 0x46, 0x2d];
    when(
      () => remote.downloadCvBytes('student-1/uuid.pdf'),
    ).thenAnswer((_) async => bytes);

    final repository = ApplicationsRepositoryImpl(
      remote,
      tempDirProvider: () async => tempDirectory,
    );

    final result = await repository.downloadCv(
      testApplication().copyWith(cvKey: 'student-1/uuid.pdf'),
    );

    expect(result, isA<Success<String>>());
    final path = (result as Success<String>).value;
    final file = File(path);
    expect(await file.exists(), isTrue);
    expect(await file.readAsBytes(), bytes);
    expect(path, contains('cv-student-1_uuid.pdf'));
  });

  test('rejects applications without an uploaded CV key', () async {
    final repository = ApplicationsRepositoryImpl(
      remote,
      tempDirProvider: () async => tempDirectory,
    );

    final result = await repository.downloadCv(testApplication());

    expect(result, isA<FailureResult<String>>());
    final failure = (result as FailureResult<String>).failure;
    expect(failure, isA<NotFoundFailure>());
  });
}
