import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../domain/entities/picked_cv.dart';
import '../../domain/entities/signed_cv_upload.dart';
import '../../domain/repositories/upload_repository.dart';

enum CvUploadStatus { initial, picking, signing, uploading, done, failure }

class CvUploadState extends Equatable {
  const CvUploadState({
    this.status = CvUploadStatus.initial,
    this.fileName,
    this.done = 0,
    this.total = 0,
    this.url,
    this.key,
    this.message,
  });

  final CvUploadStatus status;
  final String? fileName;
  final int done;
  final int total;
  final String? url;
  final String? key;
  final String? message;

  double get progress => total > 0 ? done / total : 0;

  bool get isBusy =>
      status == CvUploadStatus.picking ||
      status == CvUploadStatus.signing ||
      status == CvUploadStatus.uploading;

  bool get hasCompletedUpload =>
      status == CvUploadStatus.done && url != null && key != null;

  CvUploadState copyWith({
    CvUploadStatus? status,
    String? fileName,
    int? done,
    int? total,
    String? url,
    String? key,
    String? message,
    bool clearFileName = false,
    bool clearUrl = false,
    bool clearKey = false,
    bool clearMessage = false,
  }) {
    return CvUploadState(
      status: status ?? this.status,
      fileName: clearFileName ? null : (fileName ?? this.fileName),
      done: done ?? this.done,
      total: total ?? this.total,
      url: clearUrl ? null : (url ?? this.url),
      key: clearKey ? null : (key ?? this.key),
      message: clearMessage ? null : (message ?? this.message),
    );
  }

  @override
  List<Object?> get props => [status, fileName, done, total, url, key, message];
}

class CvUploadCubit extends Cubit<CvUploadState> {
  CvUploadCubit(this._repository) : super(const CvUploadState());

  final UploadRepository _repository;

  Future<void> pickAndUpload() async {
    emit(const CvUploadState(status: CvUploadStatus.picking));

    final pickedResult = await _repository.pickCv();
    PickedCv? picked;
    pickedResult.fold(
      onSuccess: (file) => picked = file,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: CvUploadStatus.failure,
            message: failure.message,
          ),
        );
      },
    );
    if (picked == null) {
      return;
    }

    emit(
      CvUploadState(
        status: CvUploadStatus.signing,
        fileName: picked!.name,
        total: picked!.size,
      ),
    );

    final signedResult = await _repository.signCv(file: picked!);
    SignedCvUpload? signed;
    signedResult.fold(
      onSuccess: (target) => signed = target,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: CvUploadStatus.failure,
            message: failure.message,
          ),
        );
      },
    );
    if (signed == null) {
      return;
    }

    emit(
      CvUploadState(
        status: CvUploadStatus.uploading,
        fileName: picked!.name,
        done: 0,
        total: picked!.size,
      ),
    );

    final uploadedResult = await _repository.uploadCv(
      target: signed!,
      file: picked!,
      onProgress: (done, total) {
        emit(
          state.copyWith(
            status: CvUploadStatus.uploading,
            done: done,
            total: total,
          ),
        );
      },
    );
    SignedCvUpload? uploaded;
    uploadedResult.fold(
      onSuccess: (target) => uploaded = target,
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: CvUploadStatus.failure,
            message: failure.message,
          ),
        );
      },
    );
    if (uploaded == null) {
      return;
    }

    emit(
      CvUploadState(
        status: CvUploadStatus.done,
        fileName: picked!.name,
        done: picked!.size,
        total: picked!.size,
        url: uploaded!.url,
        key: uploaded!.key,
      ),
    );
  }

  void reset() {
    emit(const CvUploadState());
  }
}
