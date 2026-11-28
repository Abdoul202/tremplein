import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/network/api_exception_mapper.dart';
import '../../domain/entities/offer.dart';
import '../../domain/entities/offer_filters.dart';
import '../../domain/repositories/offers_repository.dart';
import 'offer_list_event.dart';
import 'offer_list_state.dart';

EventTransformer<SearchChanged> _debouncedSearch(Duration duration) {
  return (events, mapper) => _switchLatest<SearchChanged>(
    events.transform(_DebounceTransformer<SearchChanged>(duration)).distinct(),
    mapper,
  );
}

Stream<Event> _switchLatest<Event>(
  Stream<Event> source,
  Stream<Event> Function(Event event) mapper,
) {
  late StreamController<Event> controller;
  StreamSubscription<Event>? sourceSubscription;
  StreamSubscription<Event>? innerSubscription;

  void cancelInner() {
    innerSubscription?.cancel();
    innerSubscription = null;
  }

  controller = StreamController<Event>(
    onListen: () {
      sourceSubscription = source.listen(
        (event) {
          cancelInner();
          innerSubscription = mapper(
            event,
          ).listen(controller.add, onError: controller.addError);
        },
        onError: controller.addError,
        onDone: () {
          cancelInner();
          controller.close();
        },
      );
    },
    onPause: () {
      sourceSubscription?.pause();
      innerSubscription?.pause();
    },
    onResume: () {
      sourceSubscription?.resume();
      innerSubscription?.resume();
    },
    onCancel: () {
      sourceSubscription?.cancel();
      cancelInner();
    },
  );
  return controller.stream;
}

class _DebounceTransformer<T> extends StreamTransformerBase<T, T> {
  const _DebounceTransformer(this.duration);

  final Duration duration;

  @override
  Stream<T> bind(Stream<T> stream) {
    late StreamController<T> controller;
    StreamSubscription<T>? subscription;
    Timer? timer;
    T? pending;
    var hasPending = false;

    void flush() {
      timer?.cancel();
      if (!hasPending || controller.isClosed) {
        return;
      }
      final value = pending as T;
      hasPending = false;
      pending = null;
      controller.add(value);
    }

    controller = StreamController<T>(
      onListen: () {
        subscription = stream.listen(
          (event) {
            pending = event;
            hasPending = true;
            timer?.cancel();
            timer = Timer(duration, flush);
          },
          onError: controller.addError,
          onDone: () {
            flush();
            subscription?.cancel();
            controller.close();
          },
        );
      },
      onPause: () => subscription?.pause(),
      onResume: () => subscription?.resume(),
      onCancel: () {
        timer?.cancel();
        subscription?.cancel();
      },
    );
    return controller.stream;
  }
}

class OfferListBloc extends Bloc<OfferListEvent, OfferListState> {
  OfferListBloc({
    required OffersRepository offersRepository,
    this.debounceDuration = const Duration(milliseconds: 350),
  }) : _repository = offersRepository,
       super(const OfferListState()) {
    on<OfferListStarted>(_onStarted);
    on<OfferListRefreshed>(_onRefreshed);
    on<SearchChanged>(
      _onSearchChanged,
      transformer: _debouncedSearch(debounceDuration),
    );
    on<OfferListFiltersChanged>(_onFiltersChanged);
  }

  final OffersRepository _repository;
  final Duration debounceDuration;

  Future<void> _onStarted(
    OfferListStarted event,
    Emitter<OfferListState> emit,
  ) async {
    await _load(state.query, emit, state.filters);
  }

  Future<void> _onRefreshed(
    OfferListRefreshed event,
    Emitter<OfferListState> emit,
  ) async {
    await _load(state.query, emit, state.filters);
  }

  Future<void> _onSearchChanged(
    SearchChanged event,
    Emitter<OfferListState> emit,
  ) async {
    await _load(event.query.trim(), emit, state.filters);
  }

  Future<void> _onFiltersChanged(
    OfferListFiltersChanged event,
    Emitter<OfferListState> emit,
  ) async {
    await _load(state.query, emit, event.filters, updateFilters: true);
  }

  Future<void> _load(
    String query,
    Emitter<OfferListState> emit,
    OfferFilters filters, {
    bool updateFilters = false,
  }) async {
    emit(
      state.copyWith(
        status: OfferListStatus.loading,
        query: query,
        filters: updateFilters ? filters : null,
        offers: const <Offer>[],
        clearFailure: true,
        fromCache: false,
      ),
    );
    await emit.forEach<OfferLoadResult>(
      _repository.watchOffers(query: query, filters: filters),
      onData: (result) => _mapLoadResult(result, query),
      onError: (Object error, StackTrace stackTrace) => state.copyWith(
        status: OfferListStatus.error,
        failure: FailureMapper.fromError(error),
      ),
    );
  }

  OfferListState _mapLoadResult(OfferLoadResult result, String query) {
    if (result.fromCache) {
      if (result.offers.isEmpty) {
        return state.copyWith(status: OfferListStatus.loading, query: query);
      }
      return state.copyWith(
        status: OfferListStatus.content,
        offers: result.offers,
        query: query,
        fromCache: true,
        clearFailure: true,
      );
    }
    if (result.failure != null) {
      return state.copyWith(
        status: OfferListStatus.error,
        failure: result.failure,
        fromCache: false,
      );
    }
    if (result.offers.isEmpty) {
      return state.copyWith(
        status: OfferListStatus.empty,
        offers: const <Offer>[],
        query: query,
        clearFailure: true,
        fromCache: false,
      );
    }
    return state.copyWith(
      status: OfferListStatus.content,
      offers: result.offers,
      query: query,
      clearFailure: true,
      fromCache: false,
    );
  }
}
