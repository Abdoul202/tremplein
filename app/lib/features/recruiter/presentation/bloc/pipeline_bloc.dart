import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/droppable.dart';
import '../../../../core/errors/failure.dart';
import '../../../applications/domain/entities/application.dart';
import '../../../applications/domain/repositories/applications_repository.dart';

enum PipelineStatus { initial, loading, empty, error, content }

class PipelineState extends Equatable {
  const PipelineState({
    this.status = PipelineStatus.initial,
    this.items = const <Application>[],
    this.filter,
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.isLoadingMore = false,
    this.failure,
  });

  final PipelineStatus status;
  final List<Application> items;
  final ApplicationStatus? filter;
  final int page;
  final int limit;
  final int total;
  final bool isLoadingMore;
  final Failure? failure;

  bool get hasMore => (page * limit) < total;

  PipelineState copyWith({
    PipelineStatus? status,
    List<Application>? items,
    ApplicationStatus? filter,
    bool clearFilter = false,
    int? page,
    int? limit,
    int? total,
    bool? isLoadingMore,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return PipelineState(
      status: status ?? this.status,
      items: items ?? this.items,
      filter: clearFilter ? null : (filter ?? this.filter),
      page: page ?? this.page,
      limit: limit ?? this.limit,
      total: total ?? this.total,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [
    status,
    items,
    filter,
    page,
    limit,
    total,
    isLoadingMore,
    failure,
  ];
}

sealed class PipelineEvent extends Equatable {
  const PipelineEvent();

  @override
  List<Object?> get props => const [];
}

final class PipelineStarted extends PipelineEvent {
  const PipelineStarted();
}

final class PipelineRefreshed extends PipelineEvent {
  const PipelineRefreshed();
}

final class PipelineStatusFilterChanged extends PipelineEvent {
  const PipelineStatusFilterChanged(this.status);

  final ApplicationStatus? status;

  @override
  List<Object?> get props => [status];
}

final class PipelineLoadNextPage extends PipelineEvent {
  const PipelineLoadNextPage();
}

class PipelineBloc extends Bloc<PipelineEvent, PipelineState> {
  PipelineBloc(this._repository) : super(const PipelineState()) {
    on<PipelineStarted>(_onStarted);
    on<PipelineRefreshed>(_onRefreshed);
    on<PipelineStatusFilterChanged>(_onFilterChanged);
    on<PipelineLoadNextPage>(
      _onNextPage,
      transformer: droppable<PipelineLoadNextPage>(),
    );
  }

  final ApplicationsRepository _repository;

  Future<void> _onStarted(PipelineStarted event, Emitter<PipelineState> emit) {
    return _loadFirstPage(state.filter, emit);
  }

  Future<void> _onRefreshed(
    PipelineRefreshed event,
    Emitter<PipelineState> emit,
  ) {
    return _loadFirstPage(state.filter, emit);
  }

  Future<void> _onFilterChanged(
    PipelineStatusFilterChanged event,
    Emitter<PipelineState> emit,
  ) {
    return _loadFirstPage(event.status, emit);
  }

  Future<void> _onNextPage(
    PipelineLoadNextPage event,
    Emitter<PipelineState> emit,
  ) async {
    if (state.status != PipelineStatus.content ||
        !state.hasMore ||
        state.isLoadingMore) {
      return;
    }
    final nextPage = state.page + 1;
    emit(state.copyWith(isLoadingMore: true));
    await _fetch(
      page: nextPage,
      filter: state.filter,
      append: true,
      emit: emit,
    );
  }

  Future<void> _loadFirstPage(
    ApplicationStatus? filter,
    Emitter<PipelineState> emit,
  ) async {
    emit(
      state.copyWith(
        status: PipelineStatus.loading,
        filter: filter,
        page: 1,
        isLoadingMore: false,
        clearFailure: true,
      ),
    );
    await _fetch(page: 1, filter: filter, append: false, emit: emit);
  }

  Future<void> _fetch({
    required int page,
    required ApplicationStatus? filter,
    required bool append,
    required Emitter<PipelineState> emit,
  }) async {
    final result = await _repository.listCompany(
      page: page,
      limit: state.limit,
      status: filter,
    );
    result.fold(
      onSuccess: (data) {
        final items = append
            ? <Application>[...state.items, ...data.items]
            : data.items;
        emit(
          state.copyWith(
            status: items.isEmpty
                ? PipelineStatus.empty
                : PipelineStatus.content,
            items: items,
            page: data.page,
            limit: data.limit,
            total: data.total,
            isLoadingMore: false,
            clearFailure: true,
          ),
        );
      },
      onFailure: (failure) {
        emit(
          state.copyWith(
            status: PipelineStatus.error,
            failure: failure,
            isLoadingMore: false,
          ),
        );
      },
    );
  }
}
