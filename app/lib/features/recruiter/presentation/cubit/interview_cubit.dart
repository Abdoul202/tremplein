import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure.dart';
import '../../../applications/domain/entities/interview.dart';
import '../../../applications/domain/repositories/interviews_repository.dart';

enum InterviewViewStatus { initial, loading, content, error }

class InterviewState extends Equatable {
  const InterviewState({
    this.status = InterviewViewStatus.initial,
    this.interviews = const <Interview>[],
    this.isMutating = false,
    this.failure,
  });

  final InterviewViewStatus status;
  final List<Interview> interviews;
  final bool isMutating;
  final Failure? failure;

  InterviewState copyWith({
    InterviewViewStatus? status,
    List<Interview>? interviews,
    bool? isMutating,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return InterviewState(
      status: status ?? this.status,
      interviews: interviews ?? this.interviews,
      isMutating: isMutating ?? this.isMutating,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, interviews, isMutating, failure];
}

class InterviewCubit extends Cubit<InterviewState> {
  InterviewCubit(this._repository) : super(const InterviewState());

  final InterviewsRepository _repository;

  Future<void> load(String applicationId) async {
    emit(
      state.copyWith(status: InterviewViewStatus.loading, clearFailure: true),
    );
    final result = await _repository.list(applicationId);
    result.fold(
      onSuccess: (interviews) {
        emit(
          state.copyWith(
            status: InterviewViewStatus.content,
            interviews: interviews,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          state.copyWith(status: InterviewViewStatus.error, failure: failure),
        );
      },
    );
  }

  Future<void> propose({
    required String applicationId,
    required DateTime scheduledAt,
    required InterviewMode mode,
    String? location,
    String? note,
  }) async {
    emit(state.copyWith(isMutating: true, clearFailure: true));
    final result = await _repository.propose(
      applicationId: applicationId,
      scheduledAt: scheduledAt,
      mode: mode,
      location: location,
      note: note,
    );
    result.fold(
      onSuccess: (interview) {
        emit(
          state.copyWith(
            status: InterviewViewStatus.content,
            interviews: <Interview>[...state.interviews, interview],
            isMutating: false,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: InterviewViewStatus.content,
            isMutating: false,
            failure: failure,
          ),
        );
      },
    );
  }

  Future<void> update({
    required String id,
    required InterviewAction action,
  }) async {
    emit(state.copyWith(isMutating: true, clearFailure: true));
    final result = await _repository.update(id: id, action: action);
    result.fold(
      onSuccess: (interview) {
        emit(
          state.copyWith(
            status: InterviewViewStatus.content,
            interviews: [
              for (final item in state.interviews)
                item.id == interview.id ? interview : item,
            ],
            isMutating: false,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: InterviewViewStatus.content,
            isMutating: false,
            failure: failure,
          ),
        );
      },
    );
  }
}
