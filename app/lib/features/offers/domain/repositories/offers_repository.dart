import 'package:equatable/equatable.dart';

import '../../../../core/errors/failure.dart';
import '../entities/offer.dart';
import '../entities/offer_filters.dart';

class OfferLoadResult extends Equatable {
  const OfferLoadResult({
    required this.offers,
    required this.fromCache,
    this.failure,
  });

  final List<Offer> offers;
  final bool fromCache;
  final Failure? failure;

  @override
  List<Object?> get props => [offers, fromCache, failure];
}

abstract interface class OffersRepository {
  Stream<OfferLoadResult> watchOffers({
    required String query,
    OfferFilters filters,
  });

  Future<Result<Offer>> getOfferById(String id);
}
