import '../../../../core/errors/failure.dart';
import '../entities/picked_cv.dart';
import '../entities/signed_cv_upload.dart';

typedef UploadProgressCallback = void Function(int done, int total);

abstract interface class UploadRepository {
  Future<Result<PickedCv>> pickCv();

  Future<Result<SignedCvUpload>> signCv({required PickedCv file});

  Future<Result<SignedCvUpload>> uploadCv({
    required SignedCvUpload target,
    required PickedCv file,
    UploadProgressCallback? onProgress,
  });
}
