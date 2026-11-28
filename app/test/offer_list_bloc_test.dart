import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/offers/domain/entities/offer.dart';
import 'package:interntrack/features/offers/domain/entities/offer_filters.dart';
import 'package:interntrack/features/offers/domain/repositories/offers_repository.dart';
import 'package:interntrack/features/offers/presentation/bloc/offer_list_bloc.dart';
import 'package:interntrack/features/offers/presentation/bloc/offer_list_event.dart';
import 'package:interntrack/features/offers/presentation/bloc/offer_list_state.dart';
import 'package:mocktail/mocktail.dart';

import 'support/test_data.dart';

class MockOffersRepository extends Mock implements OffersRepository {}

void main() {
  late MockOffersRepository repository;
  final offer = testOffer();

  setUpAll(() {
    registerFallbackValue(const OfferFilters());
  });

  setUp(() {
    repository = MockOffersRepository();
  });

  blocTest<OfferListBloc, OfferListState>(
    'emits cached content then fresh content',
    build: () {
      when(
        () => repository.watchOffers(
          query: '',
          filters: any(named: 'filters'),
        ),
      ).thenAnswer(
        (_) => Stream<OfferLoadResult>.fromIterable([
          OfferLoadResult(offers: [offer], fromCache: true),
          OfferLoadResult(offers: [offer], fromCache: false),
        ]),
      );
      return OfferListBloc(offersRepository: repository);
    },
    act: (bloc) => bloc.add(const OfferListStarted()),
    expect: () => [
      const OfferListState(status: OfferListStatus.loading),
      OfferListState(
        status: OfferListStatus.content,
        offers: [offer],
        fromCache: true,
      ),
      OfferListState(status: OfferListStatus.content, offers: [offer]),
    ],
  );

  blocTest<OfferListBloc, OfferListState>(
    'emits an empty state when the server has no offers',
    build: () {
      when(
        () => repository.watchOffers(
          query: '',
          filters: any(named: 'filters'),
        ),
      ).thenAnswer(
        (_) => Stream<OfferLoadResult>.value(
          const OfferLoadResult(offers: <Offer>[], fromCache: false),
        ),
      );
      return OfferListBloc(offersRepository: repository);
    },
    act: (bloc) => bloc.add(const OfferListStarted()),
    expect: () => [
      const OfferListState(status: OfferListStatus.loading),
      const OfferListState(status: OfferListStatus.empty),
    ],
  );

  blocTest<OfferListBloc, OfferListState>(
    'keeps cached offers when the refresh fails',
    build: () {
      when(
        () => repository.watchOffers(
          query: '',
          filters: any(named: 'filters'),
        ),
      ).thenAnswer(
        (_) => Stream<OfferLoadResult>.fromIterable([
          OfferLoadResult(offers: [offer], fromCache: true),
          const OfferLoadResult(
            offers: <Offer>[],
            fromCache: false,
            failure: NetworkFailure(),
          ),
        ]),
      );
      return OfferListBloc(offersRepository: repository);
    },
    act: (bloc) => bloc.add(const OfferListStarted()),
    expect: () => [
      const OfferListState(status: OfferListStatus.loading),
      OfferListState(
        status: OfferListStatus.content,
        offers: [offer],
        fromCache: true,
      ),
      OfferListState(
        status: OfferListStatus.error,
        offers: [offer],
        failure: const NetworkFailure(),
      ),
    ],
  );

  blocTest<OfferListBloc, OfferListState>(
    'debounces search changes by 350 ms',
    build: () {
      when(
        () => repository.watchOffers(
          query: 'stage',
          filters: any(named: 'filters'),
        ),
      ).thenAnswer(
        (_) => Stream<OfferLoadResult>.value(
          OfferLoadResult(offers: [offer], fromCache: false),
        ),
      );
      return OfferListBloc(offersRepository: repository);
    },
    act: (bloc) async {
      bloc.add(const SearchChanged('stage'));
      await Future<void>.delayed(const Duration(milliseconds: 150));
      expect(bloc.state.status, OfferListStatus.initial);
      await Future<void>.delayed(const Duration(milliseconds: 350));
    },
    expect: () => [
      const OfferListState(status: OfferListStatus.loading, query: 'stage'),
      OfferListState(
        status: OfferListStatus.content,
        offers: [offer],
        query: 'stage',
      ),
    ],
    verify: (_) {
      verify(
        () => repository.watchOffers(
          query: 'stage',
          filters: any(named: 'filters'),
        ),
      ).called(1);
    },
  );

  blocTest<OfferListBloc, OfferListState>(
    'applies field, city and duration filters to the repository call',
    build: () {
      when(
        () => repository.watchOffers(
          query: '',
          filters: const OfferFilters(
            field: 'Informatique',
            city: 'Paris',
            durationMonths: 6,
          ),
        ),
      ).thenAnswer(
        (_) => Stream<OfferLoadResult>.value(
          OfferLoadResult(offers: [offer], fromCache: false),
        ),
      );
      return OfferListBloc(offersRepository: repository);
    },
    act: (bloc) => bloc.add(
      const OfferListFiltersChanged(
        OfferFilters(field: 'Informatique', city: 'Paris', durationMonths: 6),
      ),
    ),
    expect: () => [
      const OfferListState(
        status: OfferListStatus.loading,
        filters: OfferFilters(
          field: 'Informatique',
          city: 'Paris',
          durationMonths: 6,
        ),
      ),
      OfferListState(
        status: OfferListStatus.content,
        offers: [offer],
        filters: const OfferFilters(
          field: 'Informatique',
          city: 'Paris',
          durationMonths: 6,
        ),
      ),
    ],
  );
}
