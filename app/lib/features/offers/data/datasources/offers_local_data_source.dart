import '../../../../core/storage/offers_cache.dart';
import '../models/offer_model.dart';

class OffersLocalDataSource {
  const OffersLocalDataSource(this._cache);

  final OffersCache _cache;

  Future<List<OfferModel>> getOffers(String query) async {
    final entries = await _cache.read(query);
    return entries
        .map(OfferModel.fromJson)
        .where((offer) => offer.id.isNotEmpty)
        .toList(growable: false);
  }

  Future<void> cacheOffers(String query, List<OfferModel> offers) async {
    await _cache.write(
      query,
      offers.map((offer) => offer.toJson()).toList(growable: false),
    );
  }
}
