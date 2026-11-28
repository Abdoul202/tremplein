import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/upload/domain/entities/picked_cv.dart';
import 'package:interntrack/features/upload/domain/entities/signed_cv_upload.dart';
import 'package:interntrack/features/upload/domain/repositories/upload_repository.dart';
import 'package:interntrack/features/upload/presentation/cubit/cv_upload_cubit.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m4_test_data.dart';

class MockUploadRepository extends Mock implements UploadRepository {}

void main() {
  late MockUploadRepository repository;
  late PickedCv picked;
  late SignedCvUpload signed;

  setUpAll(() {
    registerFallbackValue((int done, int total) {});
  });

  setUp(() {
    repository = MockUploadRepository();
    picked = testPickedCv();
    signed = testSignedCvUpload();
  });

  blocTest<CvUploadCubit, CvUploadState>(
    'uploads a PDF and emits progress before the done state',
    build: () {
      when(() => repository.pickCv()).thenAnswer((_) async => Success(picked));
      when(
        () => repository.signCv(file: picked),
      ).thenAnswer((_) async => Success(signed));
      when(
        () => repository.uploadCv(
          target: signed,
          file: picked,
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer((invocation) async {
        final callback =
            invocation.namedArguments[#onProgress] as UploadProgressCallback;
        callback(2, 4);
        callback(4, 4);
        return Success(signed);
      });
      return CvUploadCubit(repository);
    },
    act: (cubit) => cubit.pickAndUpload(),
    expect: () => [
      const CvUploadState(status: CvUploadStatus.picking),
      CvUploadState(
        status: CvUploadStatus.signing,
        fileName: 'cv.pdf',
        total: 4,
      ),
      CvUploadState(
        status: CvUploadStatus.uploading,
        fileName: 'cv.pdf',
        done: 0,
        total: 4,
      ),
      CvUploadState(
        status: CvUploadStatus.uploading,
        fileName: 'cv.pdf',
        done: 2,
        total: 4,
      ),
      CvUploadState(
        status: CvUploadStatus.uploading,
        fileName: 'cv.pdf',
        done: 4,
        total: 4,
      ),
      CvUploadState(
        status: CvUploadStatus.done,
        fileName: 'cv.pdf',
        done: 4,
        total: 4,
        url: signed.url,
        key: signed.key,
      ),
    ],
  );

  blocTest<CvUploadCubit, CvUploadState>(
    'rejects a non-PDF file',
    build: () {
      when(() => repository.pickCv()).thenAnswer(
        (_) async => const FailureResult<PickedCv>(
          ValidationFailure(message: 'Seuls les fichiers PDF sont acceptés.'),
        ),
      );
      return CvUploadCubit(repository);
    },
    act: (cubit) => cubit.pickAndUpload(),
    expect: () => [
      const CvUploadState(status: CvUploadStatus.picking),
      const CvUploadState(
        status: CvUploadStatus.failure,
        message: 'Seuls les fichiers PDF sont acceptés.',
      ),
    ],
  );

  blocTest<CvUploadCubit, CvUploadState>(
    'rejects a file larger than 5 MB',
    build: () {
      when(() => repository.pickCv()).thenAnswer(
        (_) async => const FailureResult<PickedCv>(
          ValidationFailure(message: 'Le CV ne doit pas dépasser 5 Mo.'),
        ),
      );
      return CvUploadCubit(repository);
    },
    act: (cubit) => cubit.pickAndUpload(),
    expect: () => [
      const CvUploadState(status: CvUploadStatus.picking),
      const CvUploadState(
        status: CvUploadStatus.failure,
        message: 'Le CV ne doit pas dépasser 5 Mo.',
      ),
    ],
  );

  blocTest<CvUploadCubit, CvUploadState>(
    'emits a failure when signing the upload fails',
    build: () {
      when(() => repository.pickCv()).thenAnswer((_) async => Success(picked));
      when(() => repository.signCv(file: picked)).thenAnswer(
        (_) async => const FailureResult<SignedCvUpload>(
          ForbiddenFailure(
            message: 'Lien de téléversement invalide ou expiré.',
          ),
        ),
      );
      return CvUploadCubit(repository);
    },
    act: (cubit) => cubit.pickAndUpload(),
    expect: () => [
      const CvUploadState(status: CvUploadStatus.picking),
      CvUploadState(
        status: CvUploadStatus.signing,
        fileName: 'cv.pdf',
        total: 4,
      ),
      const CvUploadState(
        status: CvUploadStatus.failure,
        fileName: 'cv.pdf',
        total: 4,
        message: 'Lien de téléversement invalide ou expiré.',
      ),
    ],
  );

  blocTest<CvUploadCubit, CvUploadState>(
    'emits a failure when the signed PUT fails',
    build: () {
      when(() => repository.pickCv()).thenAnswer((_) async => Success(picked));
      when(
        () => repository.signCv(file: picked),
      ).thenAnswer((_) async => Success(signed));
      when(
        () => repository.uploadCv(
          target: signed,
          file: picked,
          onProgress: any(named: 'onProgress'),
        ),
      ).thenAnswer(
        (_) async => const FailureResult<SignedCvUpload>(
          ValidationFailure(
            fieldErrors: <String, String>{'cvKey': 'Clé de CV invalide'},
          ),
        ),
      );
      return CvUploadCubit(repository);
    },
    act: (cubit) => cubit.pickAndUpload(),
    expect: () => [
      const CvUploadState(status: CvUploadStatus.picking),
      CvUploadState(
        status: CvUploadStatus.signing,
        fileName: 'cv.pdf',
        total: 4,
      ),
      CvUploadState(
        status: CvUploadStatus.uploading,
        fileName: 'cv.pdf',
        done: 0,
        total: 4,
      ),
      CvUploadState(
        status: CvUploadStatus.failure,
        fileName: 'cv.pdf',
        done: 0,
        total: 4,
        message: 'Veuillez corriger les champs indiqués.',
      ),
    ],
  );
}
