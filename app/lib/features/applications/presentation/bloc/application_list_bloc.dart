import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/bloc/droppable.dart';
import '../../../../core/errors/failure.dart';
import '../../domain/entities/application.dart';
import '../../domain/repositories/applications_repository.dart';

enum ApplicationListStatus { initial, loading, empty, error, content }

class ApplicationListState extends Equatable {
  const ApplicationListState({
    this.status = ApplicationListStatus.initial,
    this.items = const <Application>[],
    this.filter,
    this.page = 1,
    this.limit = 20,
    this.total = 0,
    this.isLoadingMore = false,
    this.failure,
  });

  final ApplicationListStatus status;
  final List<Application> items;
  final ApplicationStatus? filter;
  final int page;
  final int limit;
  final int total;
  final bool isLoadingMore;
  final Failure? failure;

  bool get hasMore => (page * limit) < total;

  ApplicationListState copyWith({
    ApplicationListStatus? status,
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
    return ApplicationListState(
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

sealed class ApplicationListEvent extends Equatable {
  const ApplicationListEvent();

  @override
  List<Object?> get props => const [];
}

final class ApplicationListStarted extends ApplicationListEvent {
  const ApplicationListStarted();
}

final class ApplicationListRefreshed extends ApplicationListEvent {
  const ApplicationListRefreshed();
}

final class ApplicationListStatusFilterChanged extends ApplicationListEvent {
  const ApplicationListStatusFilterChanged(this.status);

  final ApplicationStatus? status;

  @override
  List<Object?> get props => [status];
}

final class ApplicationListLoadNextPage extends ApplicationListEvent {
  const ApplicationListLoadNextPage();
}

class ApplicationListBloc
    extends Bloc<ApplicationListEvent, ApplicationListState> {
  ApplicationListBloc(this._repository) : super(const ApplicationListState()) {
    on<ApplicationListStarted>(_onStarted);
    on<ApplicationListRefreshed>(_onRefreshed);
    on<ApplicationListStatusFilterChanged>(_onFilterChanged);
    on<ApplicationListLoadNextPage>(
      _onNextPage,
      transformer: droppable<ApplicationListLoadNextPage>(),
    );
  }

  final ApplicationsRepository _repository;

  Future<void> _onStarted(
    ApplicationListStarted event,
    Emitter<ApplicationListState> emit,
  ) {
    return _loadFirstPage(state.filter, emit);
  }

  Future<void> _onRefreshed(
    ApplicationListRefreshed event,
    Emitter<ApplicationListState> emit,
  ) {
    return _loadFirstPage(state.filter, emit);
  }

  Future<void> _onFilterChanged(
    ApplicationListStatusFilterChanged event,
    Emitter<ApplicationListState> emit,
  ) {
    return _loadFirstPage(event.status, emit);
  }

  Future<void> _onNextPage(
    ApplicationListLoadNextPage event,
    Emitter<ApplicationListState> emit,
  ) async {
    if (state.status != ApplicationListStatus.content ||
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
    Emitter<ApplicationListState> emit,
  ) async {
    emit(
      state.copyWith(
        status: ApplicationListStatus.loading,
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
    required Emitter<ApplicationListState> emit,
  }) async {
    final result = await _repository.listMine(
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
                ? ApplicationListStatus.empty
                : ApplicationListStatus.content,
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
            status: ApplicationListStatus.error,
            failure: failure,
            isLoadingMore: false,
          ),
        );
      },
    );
  }
}
