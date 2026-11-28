import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure.dart';
import '../../../applications/domain/entities/application.dart';
import '../../../applications/domain/repositories/applications_repository.dart';

enum PipelineBoardStatus { initial, loading, error, content }

class PipelineBoardColumn extends Equatable {
  const PipelineBoardColumn({required this.status, required this.items});

  final ApplicationStatus status;
  final List<Application> items;

  @override
  List<Object?> get props => [status, items];
}

class PipelineBoardState extends Equatable {
  const PipelineBoardState({
    this.status = PipelineBoardStatus.initial,
    this.columns = const <PipelineBoardColumn>[],
    this.truncated = false,
    this.failure,
  });

  final PipelineBoardStatus status;
  final List<PipelineBoardColumn> columns;
  final bool truncated;
  final Failure? failure;

  PipelineBoardState copyWith({
    PipelineBoardStatus? status,
    List<PipelineBoardColumn>? columns,
    bool? truncated,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return PipelineBoardState(
      status: status ?? this.status,
      columns: columns ?? this.columns,
      truncated: truncated ?? this.truncated,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, columns, truncated, failure];
}

sealed class PipelineBoardEvent extends Equatable {
  const PipelineBoardEvent();

  @override
  List<Object?> get props => const [];
}

final class PipelineBoardStarted extends PipelineBoardEvent {
  const PipelineBoardStarted();
}

final class PipelineBoardRefreshed extends PipelineBoardEvent {
  const PipelineBoardRefreshed();
}

class PipelineBoardBloc extends Bloc<PipelineBoardEvent, PipelineBoardState> {
  PipelineBoardBloc(this._repository) : super(const PipelineBoardState()) {
    on<PipelineBoardStarted>(_onStarted);
    on<PipelineBoardRefreshed>(_onRefreshed);
  }

  final ApplicationsRepository _repository;

  static const List<ApplicationStatus> _columnOrder = <ApplicationStatus>[
    ApplicationStatus.applied,
    ApplicationStatus.reviewing,
    ApplicationStatus.interview,
    ApplicationStatus.offer,
    ApplicationStatus.accepted,
    ApplicationStatus.rejected,
  ];

  Future<void> _onStarted(
    PipelineBoardStarted event,
    Emitter<PipelineBoardState> emit,
  ) {
    return _load(emit);
  }

  Future<void> _onRefreshed(
    PipelineBoardRefreshed event,
    Emitter<PipelineBoardState> emit,
  ) {
    return _load(emit);
  }

  Future<void> _load(Emitter<PipelineBoardState> emit) async {
    emit(
      state.copyWith(status: PipelineBoardStatus.loading, clearFailure: true),
    );
    final result = await _repository.listCompany(page: 1, limit: 50);
    result.fold(
      onSuccess: (page) {
        final columns = <PipelineBoardColumn>[
          for (final status in _columnOrder)
            PipelineBoardColumn(
              status: status,
              items: [
                for (final application in page.items)
                  if (application.status == status) application,
              ],
            ),
        ];
        emit(
          state.copyWith(
            status: PipelineBoardStatus.content,
            columns: columns,
            truncated: page.total > page.items.length,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          state.copyWith(status: PipelineBoardStatus.error, failure: failure),
        );
      },
    );
  }
}
