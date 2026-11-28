import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_exception_mapper.dart';
import '../../domain/entities/offer.dart';
import '../../domain/entities/offer_filters.dart';
import '../../domain/repositories/offers_repository.dart';
import '../datasources/offers_local_data_source.dart';
import '../datasources/offers_remote_data_source.dart';
import '../models/offer_model.dart';

class OffersRepositoryImpl implements OffersRepository {
  const OffersRepositoryImpl({
    required OffersRemoteDataSource remoteDataSource,
    required OffersLocalDataSource localDataSource,
  }) : _remote = remoteDataSource,
       _local = localDataSource;

  final OffersRemoteDataSource _remote;
  final OffersLocalDataSource _local;

  @override
  Stream<OfferLoadResult> watchOffers({
    required String query,
    OfferFilters filters = const OfferFilters(),
  }) async* {
    final normalizedQuery = query.trim();
    final cacheKey = [
      normalizedQuery,
      filters.cacheKey,
    ].where((part) => part.isNotEmpty).join('|');

    try {
      final cached = await _local.getOffers(cacheKey);
      yield OfferLoadResult(offers: cached, fromCache: true);
    } catch (_) {
      yield const OfferLoadResult(offers: <Offer>[], fromCache: true);
    }

    try {
      final remote = await _remote.getOffers(
        query: normalizedQuery,
        filters: filters,
      );
      await _cacheQuietly(cacheKey, remote);
      yield OfferLoadResult(offers: remote, fromCache: false);
    } catch (error) {
      yield OfferLoadResult(
        offers: const <Offer>[],
        fromCache: false,
        failure: FailureMapper.fromError(error),
      );
    }
  }

  @override
  Future<Result<Offer>> getOfferById(String id) async {
    try {
      final offer = await _remote.getOfferById(id);
      return Success<Offer>(offer);
    } catch (error) {
      return FailureResult<Offer>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<Offer>> createOffer({
    required String title,
    required String field,
    required String city,
    required int durationMonths,
    required String description,
  }) async {
    try {
      final offer = await _remote.createOffer(
        title: title,
        field: field,
        city: city,
        durationMonths: durationMonths,
        description: description,
      );
      return Success<Offer>(offer);
    } catch (error) {
      return FailureResult<Offer>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<List<Offer>>> listMine() async {
    try {
      return Success<List<Offer>>(await _remote.listMine());
    } catch (error) {
      return FailureResult<List<Offer>>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<Offer>> closeOffer(String id) async {
    try {
      final offer = await _remote.closeOffer(id);
      return Success<Offer>(offer);
    } catch (error) {
      return FailureResult<Offer>(FailureMapper.fromError(error));
    }
  }

  Future<void> _cacheQuietly(String query, List<OfferModel> offers) async {
    try {
      await _local.cacheOffers(query, offers);
    } catch (_) {
      return;
    }
  }
}
