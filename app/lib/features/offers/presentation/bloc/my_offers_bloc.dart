import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/offer.dart';
import '../../domain/repositories/offers_repository.dart';

enum MyOffersStatus { initial, loading, empty, error, content }

class MyOffersState extends Equatable {
  const MyOffersState({
    this.status = MyOffersStatus.initial,
    this.offers = const <Offer>[],
    this.isClosing = false,
    this.failure,
  });

  final MyOffersStatus status;
  final List<Offer> offers;
  final bool isClosing;
  final Failure? failure;

  MyOffersState copyWith({
    MyOffersStatus? status,
    List<Offer>? offers,
    bool? isClosing,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return MyOffersState(
      status: status ?? this.status,
      offers: offers ?? this.offers,
      isClosing: isClosing ?? this.isClosing,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, offers, isClosing, failure];
}

sealed class MyOffersEvent extends Equatable {
  const MyOffersEvent();

  @override
  List<Object?> get props => const [];
}

final class MyOffersStarted extends MyOffersEvent {
  const MyOffersStarted();
}

final class MyOffersRefreshed extends MyOffersEvent {
  const MyOffersRefreshed();
}

final class MyOfferCloseRequested extends MyOffersEvent {
  const MyOfferCloseRequested(this.id);

  final String id;

  @override
  List<Object?> get props => [id];
}

class MyOffersBloc extends Bloc<MyOffersEvent, MyOffersState> {
  MyOffersBloc(this._repository) : super(const MyOffersState()) {
    on<MyOffersStarted>(_onStarted);
    on<MyOffersRefreshed>(_onRefreshed);
    on<MyOfferCloseRequested>(_onCloseRequested);
  }

  final OffersRepository _repository;

  Future<void> _onStarted(MyOffersStarted event, Emitter<MyOffersState> emit) {
    return _load(emit);
  }

  Future<void> _onRefreshed(
    MyOffersRefreshed event,
    Emitter<MyOffersState> emit,
  ) {
    return _load(emit);
  }

  Future<void> _onCloseRequested(
    MyOfferCloseRequested event,
    Emitter<MyOffersState> emit,
  ) async {
    if (state.isClosing) {
      return;
    }
    emit(state.copyWith(isClosing: true, clearFailure: true));
    final result = await _repository.closeOffer(event.id);
    await result.fold(
      onSuccess: (_) => _load(emit),
      onFailure: (failure) async {
        emit(state.copyWith(isClosing: false, failure: failure));
      },
    );
  }

  Future<void> _load(Emitter<MyOffersState> emit) async {
    emit(state.copyWith(status: MyOffersStatus.loading, clearFailure: true));
    final result = await _repository.listMine();
    result.fold(
      onSuccess: (offers) => emit(
        state.copyWith(
          status: offers.isEmpty
              ? MyOffersStatus.empty
              : MyOffersStatus.content,
          offers: offers,
          isClosing: false,
          clearFailure: true,
        ),
      ),
      onFailure: (failure) => emit(
        state.copyWith(
          status: MyOffersStatus.error,
          isClosing: false,
          failure: failure,
        ),
      ),
    );
  }
}
