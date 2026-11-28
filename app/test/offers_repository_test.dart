import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/offers/data/datasources/offers_local_data_source.dart';
import 'package:interntrack/features/offers/data/datasources/offers_remote_data_source.dart';
import 'package:interntrack/features/offers/data/models/offer_model.dart';
import 'package:interntrack/features/offers/data/repositories/offers_repository_impl.dart';
import 'package:interntrack/features/offers/domain/entities/offer.dart';
import 'package:interntrack/features/offers/domain/entities/offer_filters.dart';
import 'package:interntrack/features/offers/domain/repositories/offers_repository.dart';
import 'package:mocktail/mocktail.dart';

class MockOffersRemoteDataSource extends Mock
    implements OffersRemoteDataSource {}

class MockOffersLocalDataSource extends Mock implements OffersLocalDataSource {}

void main() {
  setUpAll(() {
    registerFallbackValue(const OfferFilters());
  });

  late MockOffersRemoteDataSource remote;
  late MockOffersLocalDataSource local;
  late OffersRepository repository;

  setUp(() {
    remote = MockOffersRemoteDataSource();
    local = MockOffersLocalDataSource();
    repository = OffersRepositoryImpl(
      remoteDataSource: remote,
      localDataSource: local,
    );
  });

  OfferModel model(String id) {
    return OfferModel(
      id: id,
      companyId: 'company-1',
      companyName: 'InternTrack Demo',
      title: 'Stage Flutter',
      field: 'Informatique',
      city: 'Paris',
      durationMonths: 6,
      description: 'Développer une application mobile Flutter.',
      status: OfferStatus.published,
      createdAt: DateTime.utc(2026, 1, 15),
    );
  }

  test(
    'emits cached offers before remote offers and caches the result',
    () async {
      final cached = model('cached');
      final fresh = model('fresh');
      when(() => local.getOffers('')).thenAnswer((_) async => [cached]);
      when(
        () => remote.getOffers(
          query: '',
          filters: any(named: 'filters'),
        ),
      ).thenAnswer((_) async => [fresh]);
      when(() => local.cacheOffers('', [fresh])).thenAnswer((_) async {});

      await expectLater(
        repository.watchOffers(query: ''),
        emitsInOrder([
          isA<OfferLoadResult>()
              .having((result) => result.fromCache, 'fromCache', true)
              .having(
                (result) => result.offers.map((offer) => offer.id).toList(),
                'ids',
                ['cached'],
              ),
          isA<OfferLoadResult>()
              .having((result) => result.fromCache, 'fromCache', false)
              .having(
                (result) => result.offers.map((offer) => offer.id).toList(),
                'ids',
                ['fresh'],
              ),
          emitsDone,
        ]),
      );

      verify(() => local.cacheOffers('', [fresh])).called(1);
    },
  );

  test(
    'passes filters to the remote data source and caches by filter key',
    () async {
      const filters = OfferFilters(field: 'Informatique', durationMonths: 6);
      final fresh = model('filtered');
      when(
        () => local.getOffers('field:Informatique|dur:6'),
      ).thenAnswer((_) async => <OfferModel>[]);
      when(
        () => remote.getOffers(query: '', filters: filters),
      ).thenAnswer((_) async => [fresh]);
      when(
        () => local.cacheOffers('field:Informatique|dur:6', [fresh]),
      ).thenAnswer((_) async {});

      await expectLater(
        repository.watchOffers(query: '', filters: filters),
        emitsInOrder([
          isA<OfferLoadResult>()
              .having((result) => result.fromCache, 'fromCache', true)
              .having((result) => result.offers, 'offers', isEmpty),
          isA<OfferLoadResult>()
              .having((result) => result.fromCache, 'fromCache', false)
              .having(
                (result) => result.offers.map((o) => o.id).toList(),
                'ids',
                ['filtered'],
              ),
          emitsDone,
        ]),
      );

      verify(
        () => local.cacheOffers('field:Informatique|dur:6', [fresh]),
      ).called(1);
    },
  );

  test('maps a network exception to a failure at the data border', () async {
    final exception = DioException(
      requestOptions: RequestOptions(path: '/offers'),
      type: DioExceptionType.connectionError,
    );
    when(() => local.getOffers('')).thenAnswer((_) async => <OfferModel>[]);
    when(
      () => remote.getOffers(
        query: '',
        filters: any(named: 'filters'),
      ),
    ).thenThrow(exception);

    await expectLater(
      repository.watchOffers(query: ''),
      emitsInOrder([
        isA<OfferLoadResult>()
            .having((result) => result.fromCache, 'fromCache', true)
            .having((result) => result.offers, 'offers', isEmpty),
        isA<OfferLoadResult>()
            .having((result) => result.fromCache, 'fromCache', false)
            .having(
              (result) => result.failure,
              'failure',
              isA<NetworkFailure>(),
            ),
        emitsDone,
      ]),
    );
  });
}
