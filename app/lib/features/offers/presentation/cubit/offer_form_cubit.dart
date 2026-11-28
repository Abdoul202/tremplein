import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/offer.dart';
import '../../domain/repositories/offers_repository.dart';

enum OfferFormStatus { initial, submitting, success, failure }

class OfferFormState extends Equatable {
  const OfferFormState({
    this.status = OfferFormStatus.initial,
    this.offer,
    this.failure,
  });

  final OfferFormStatus status;
  final Offer? offer;
  final Failure? failure;

  OfferFormState copyWith({
    OfferFormStatus? status,
    Offer? offer,
    Failure? failure,
    bool clearFailure = false,
  }) {
    return OfferFormState(
      status: status ?? this.status,
      offer: offer ?? this.offer,
      failure: clearFailure ? null : (failure ?? this.failure),
    );
  }

  @override
  List<Object?> get props => [status, offer, failure];
}

class OfferFormCubit extends Cubit<OfferFormState> {
  OfferFormCubit(this._repository) : super(const OfferFormState());

  final OffersRepository _repository;

  Future<void> submit({
    required String title,
    required String field,
    required String city,
    required int durationMonths,
    required String description,
  }) async {
    emit(
      state.copyWith(status: OfferFormStatus.submitting, clearFailure: true),
    );
    final result = await _repository.createOffer(
      title: title,
      field: field,
      city: city,
      durationMonths: durationMonths,
      description: description,
    );
    result.fold(
      onSuccess: (offer) =>
          emit(state.copyWith(status: OfferFormStatus.success, offer: offer)),
      onFailure: (failure) => emit(
        state.copyWith(status: OfferFormStatus.failure, failure: failure),
      ),
    );
  }
}
