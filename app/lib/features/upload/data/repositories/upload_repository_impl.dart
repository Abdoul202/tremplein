import 'dart:io';

import 'package:http/http.dart';

import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_exception_mapper.dart';
import '../../domain/entities/picked_cv.dart';
import '../../domain/entities/signed_cv_upload.dart';
import '../../domain/repositories/upload_repository.dart';
import '../datasources/cv_file_picker_data_source.dart';
import '../datasources/upload_remote_data_source.dart';
import '../exceptions/upload_exceptions.dart';

class UploadRepositoryImpl implements UploadRepository {
  const UploadRepositoryImpl({
    required CvFilePickerDataSource pickerDataSource,
    required UploadRemoteDataSource remoteDataSource,
  }) : _picker = pickerDataSource,
       _remote = remoteDataSource;

  final CvFilePickerDataSource _picker;
  final UploadRemoteDataSource _remote;

  @override
  Future<Result<PickedCv>> pickCv() async {
    try {
      final file = await _picker.pickCv();
      if (!file.isPdf) {
        throw const CvInvalidFileException(
          'Seuls les fichiers PDF sont acceptés.',
        );
      }
      if (!file.isWithinLimit || file.bytes.length > UploadLimits.maxBytes) {
        throw const CvInvalidFileException('Le CV ne doit pas dépasser 5 Mo.');
      }
      return Success<PickedCv>(file);
    } on CvPickCancelled {
      return const FailureResult<PickedCv>(
        ValidationFailure(message: 'Aucun fichier sélectionné.'),
      );
    } on CvInvalidFileException catch (error) {
      return FailureResult<PickedCv>(ValidationFailure(message: error.message));
    } catch (error) {
      return FailureResult<PickedCv>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<SignedCvUpload>> signCv({required PickedCv file}) async {
    try {
      final target = await _remote.signCv(fileName: file.name, size: file.size);
      return Success<SignedCvUpload>(target);
    } catch (error) {
      return FailureResult<SignedCvUpload>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<SignedCvUpload>> uploadCv({
    required SignedCvUpload target,
    required PickedCv file,
    UploadProgressCallback? onProgress,
  }) async {
    try {
      await _remote.uploadCv(
        target: target,
        bytes: file.bytes,
        onProgress: onProgress,
      );
      return Success<SignedCvUpload>(target);
    } on UploadHttpException catch (error) {
      return FailureResult<SignedCvUpload>(
        FailureMapper.fromHttpResponse(
          statusCode: error.statusCode,
          body: error.body,
        ),
      );
    } on ClientException {
      return const FailureResult<SignedCvUpload>(NetworkFailure());
    } on SocketException {
      return const FailureResult<SignedCvUpload>(NetworkFailure());
    } catch (error) {
      return FailureResult<SignedCvUpload>(FailureMapper.fromError(error));
    }
  }
}
