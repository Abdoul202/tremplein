import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/application.dart';
import '../../domain/repositories/applications_repository.dart';

enum ApplicationDetailStatus { initial, loading, content, error }

class ApplicationDetailState extends Equatable {
  const ApplicationDetailState({
    this.status = ApplicationDetailStatus.initial,
    this.application,
    this.isUpdating = false,
    this.failure,
  });

  final ApplicationDetailStatus status;
  final Application? application;
  final bool isUpdating;
  final Failure? failure;

  ApplicationDetailState copyWith({
    ApplicationDetailStatus? status,
    Application? application,
    bool? isUpdating,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return ApplicationDetailState(
      status: status ?? this.status,
      application: application ?? this.application,
      isUpdating: isUpdating ?? this.isUpdating,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, application, isUpdating, failure];
}

sealed class ApplicationDetailEvent extends Equatable {
  const ApplicationDetailEvent();

  @override
  List<Object?> get props => const [];
}

final class ApplicationDetailStarted extends ApplicationDetailEvent {
  const ApplicationDetailStarted(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class ApplicationDetailRefreshed extends ApplicationDetailEvent {
  const ApplicationDetailRefreshed(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

final class ApplicationStatusChangeRequested extends ApplicationDetailEvent {
  const ApplicationStatusChangeRequested({
    required this.id,
    required this.status,
  });

  final String id;
  final ApplicationStatus status;

  @override
  List<Object?> get props => [id, status];
}

class ApplicationDetailBloc
    extends Bloc<ApplicationDetailEvent, ApplicationDetailState> {
  ApplicationDetailBloc(this._repository)
    : super(const ApplicationDetailState()) {
    on<ApplicationDetailStarted>(_onStarted);
    on<ApplicationDetailRefreshed>(_onRefreshed);
    on<ApplicationStatusChangeRequested>(_onStatusChanged);
  }

  final ApplicationsRepository _repository;

  Future<void> _onStarted(
    ApplicationDetailStarted event,
    Emitter<ApplicationDetailState> emit,
  ) {
    return _load(event.id, emit);
  }

  Future<void> _onRefreshed(
    ApplicationDetailRefreshed event,
    Emitter<ApplicationDetailState> emit,
  ) {
    return _load(event.id, emit);
  }

  Future<void> _load(String id, Emitter<ApplicationDetailState> emit) async {
    emit(
      state.copyWith(
        status: ApplicationDetailStatus.loading,
        clearFailure: true,
      ),
    );
    final result = await _repository.getById(id);
    result.fold(
      onSuccess: (application) {
        emit(
          state.copyWith(
            status: ApplicationDetailStatus.content,
            application: application,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: ApplicationDetailStatus.error,
            failure: failure,
          ),
        );
      },
    );
  }

  Future<void> _onStatusChanged(
    ApplicationStatusChangeRequested event,
    Emitter<ApplicationDetailState> emit,
  ) async {
    final previous = state.application;
    if (previous == null || state.isUpdating) {
      return;
    }
    emit(
      state.copyWith(
        application: previous.copyWith(status: event.status),
        isUpdating: true,
        clearFailure: true,
      ),
    );
    final result = await _repository.updateStatus(
      id: event.id,
      status: event.status,
    );
    result.fold(
      onSuccess: (application) {
        emit(
          state.copyWith(
            status: ApplicationDetailStatus.content,
            application: application,
            isUpdating: false,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: ApplicationDetailStatus.content,
            application: previous,
            isUpdating: false,
            failure: failure,
          ),
        );
      },
    );
  }
}
