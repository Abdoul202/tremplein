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

  Future<Result<Offer>> createOffer({
    required String title,
    required String field,
    required String city,
    required int durationMonths,
    required String description,
  });

  Future<Result<List<Offer>>> listMine();

  Future<Result<Offer>> closeOffer(String id);
}
