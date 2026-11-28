import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure.dart';
import '../../../applications/domain/entities/application.dart';
import '../../domain/entities/placement.dart';
import '../../domain/repositories/placement_repository.dart';

enum PlacementStatus { initial, loading, empty, error, content }

class PlacementState extends Equatable {
  const PlacementState({
    this.status = PlacementStatus.initial,
    this.items = const <Placement>[],
    this.filter,
    this.failure,
  });

  final PlacementStatus status;
  final List<Placement> items;
  final ApplicationStatus? filter;
  final Failure? failure;

  PlacementState copyWith({
    PlacementStatus? status,
    List<Placement>? items,
    ApplicationStatus? filter,
    bool clearFilter = false,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return PlacementState(
      status: status ?? this.status,
      items: items ?? this.items,
      filter: clearFilter ? null : (filter ?? this.filter),
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, items, filter, failure];
}

sealed class PlacementEvent extends Equatable {
  const PlacementEvent();

  @override
  List<Object?> get props => const [];
}

final class PlacementStarted extends PlacementEvent {
  const PlacementStarted();
}

final class PlacementRefreshed extends PlacementEvent {
  const PlacementRefreshed();
}

final class PlacementStatusFilterChanged extends PlacementEvent {
  const PlacementStatusFilterChanged(this.status);

  final ApplicationStatus? status;

  @override
  List<Object?> get props => [status];
}

class PlacementBloc extends Bloc<PlacementEvent, PlacementState> {
  PlacementBloc(this._repository) : super(const PlacementState()) {
    on<PlacementStarted>(_onStarted);
    on<PlacementRefreshed>(_onRefreshed);
    on<PlacementStatusFilterChanged>(_onFilterChanged);
  }

  final PlacementRepository _repository;

  Future<void> _onStarted(
    PlacementStarted event,
    Emitter<PlacementState> emit,
  ) {
    return _load(state.filter, emit);
  }

  Future<void> _onRefreshed(
    PlacementRefreshed event,
    Emitter<PlacementState> emit,
  ) {
    return _load(state.filter, emit);
  }

  Future<void> _onFilterChanged(
    PlacementStatusFilterChanged event,
    Emitter<PlacementState> emit,
  ) {
    return _load(event.status, emit);
  }

  Future<void> _load(
    ApplicationStatus? filter,
    Emitter<PlacementState> emit,
  ) async {
    emit(
      state.copyWith(
        status: PlacementStatus.loading,
        filter: filter,
        clearFailure: true,
      ),
    );
    final result = await _repository.getPlacements(status: filter);
    result.fold(
      onSuccess: (items) {
        emit(
          state.copyWith(
            status: items.isEmpty
                ? PlacementStatus.empty
                : PlacementStatus.content,
            items: items,
          ),
        );
      },
      onFailure: (failure) {
        emit(state.copyWith(status: PlacementStatus.error, failure: failure));
      },
    );
  }
}
