import 'package:equatable/equatable.dart';

import '../../../../core/errors/failure.dart';
import '../../domain/entities/offer.dart';

enum OfferListStatus {
  initial,
  loading,
  empty,
  error,
  content;

  bool get isLoading => this == OfferListStatus.loading;
}

class OfferListState extends Equatable {
  const OfferListState({
    this.status = OfferListStatus.initial,
    this.offers = const <Offer>[],
    this.query = '',
    this.failure,
    this.fromCache = false,
  });

  final OfferListStatus status;
  final List<Offer> offers;
  final String query;
  final Failure? failure;
  final bool fromCache;

  OfferListState copyWith({
    OfferListStatus? status,
    List<Offer>? offers,
    String? query,
    Failure? failure,
    bool clearFailure = false,
    bool? fromCache,
  }) {
    return OfferListState(
      status: status ?? this.status,
      offers: offers ?? this.offers,
      query: query ?? this.query,
      failure: clearFailure ? null : (failure ?? this.failure),
      fromCache: fromCache ?? this.fromCache,
    );
  }

  @override
  List<Object?> get props => [status, offers, query, failure, fromCache];
}
