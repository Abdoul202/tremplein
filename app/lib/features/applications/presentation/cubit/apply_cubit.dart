import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/repositories/applications_repository.dart';

enum ApplyStatus { initial, submitting, success, failure }

class ApplyState extends Equatable {
  const ApplyState({
    this.status = ApplyStatus.initial,
    this.applicationId,
    this.failure,
  });

  final ApplyStatus status;
  final String? applicationId;
  final Failure? failure;

  ApplyState copyWith({
    ApplyStatus? status,
    String? applicationId,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return ApplyState(
      status: status ?? this.status,
      applicationId: applicationId ?? this.applicationId,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, applicationId, failure];
}

class ApplyCubit extends Cubit<ApplyState> {
  ApplyCubit(this._repository) : super(const ApplyState());

  final ApplicationsRepository _repository;

  Future<void> submit({
    required String offerId,
    String? cvUrl,
    String? cvKey,
    String? coverLetter,
  }) async {
    emit(state.copyWith(status: ApplyStatus.submitting, clearFailure: true));
    final result = cvKey != null
        ? await _repository.apply(
            offerId: offerId,
            cvKey: cvKey,
            coverLetter: coverLetter,
          )
        : await _repository.apply(
            offerId: offerId,
            cvUrl: cvUrl,
            coverLetter: coverLetter,
          );
    result.fold(
      onSuccess: (application) {
        emit(
          state.copyWith(
            status: ApplyStatus.success,
            applicationId: application.id,
          ),
        );
      },
      onFailure: (failure) {
        emit(state.copyWith(status: ApplyStatus.failure, failure: failure));
      },
    );
  }
}
