import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/offers/domain/entities/offer.dart';
import 'package:interntrack/features/offers/domain/entities/offer_filters.dart';
import 'package:interntrack/features/offers/domain/repositories/offers_repository.dart';
import 'package:interntrack/features/offers/presentation/bloc/my_offers_bloc.dart';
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

  blocTest<MyOffersBloc, MyOffersState>(
    'loads the published offers of the recruiter',
    build: () {
      when(
        () => repository.listMine(),
      ).thenAnswer((_) async => Success<List<Offer>>([offer]));
      return MyOffersBloc(repository);
    },
    act: (bloc) => bloc.add(const MyOffersStarted()),
    expect: () => [
      const MyOffersState(status: MyOffersStatus.loading),
      MyOffersState(status: MyOffersStatus.content, offers: [offer]),
    ],
  );

  blocTest<MyOffersBloc, MyOffersState>(
    'emits an empty state when no offer is published yet',
    build: () {
      when(
        () => repository.listMine(),
      ).thenAnswer((_) async => Success<List<Offer>>(<Offer>[]));
      return MyOffersBloc(repository);
    },
    act: (bloc) => bloc.add(const MyOffersStarted()),
    expect: () => [
      const MyOffersState(status: MyOffersStatus.loading),
      const MyOffersState(status: MyOffersStatus.empty),
    ],
  );

  blocTest<MyOffersBloc, MyOffersState>(
    'emits an error state when the offers cannot be loaded',
    build: () {
      when(() => repository.listMine()).thenAnswer(
        (_) async => FailureResult<List<Offer>>(const NetworkFailure()),
      );
      return MyOffersBloc(repository);
    },
    act: (bloc) => bloc.add(const MyOffersStarted()),
    expect: () => [
      const MyOffersState(status: MyOffersStatus.loading),
      const MyOffersState(
        status: MyOffersStatus.error,
        failure: NetworkFailure(),
      ),
    ],
  );

  blocTest<MyOffersBloc, MyOffersState>(
    'closes an offer and reloads the list',
    build: () {
      var call = 0;
      when(() => repository.listMine()).thenAnswer((_) async {
        call += 1;
        return Success<List<Offer>>(call == 1 ? [offer] : <Offer>[]);
      });
      when(
        () => repository.closeOffer(offer.id),
      ).thenAnswer((_) async => Success<Offer>(offer));
      return MyOffersBloc(repository);
    },
    act: (bloc) async {
      bloc.add(const MyOffersStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(MyOfferCloseRequested(offer.id));
    },
    expect: () => [
      const MyOffersState(status: MyOffersStatus.loading),
      MyOffersState(status: MyOffersStatus.content, offers: [offer]),
      MyOffersState(
        status: MyOffersStatus.content,
        offers: [offer],
        isClosing: true,
      ),
      MyOffersState(
        status: MyOffersStatus.loading,
        offers: [offer],
        isClosing: true,
      ),
      const MyOffersState(status: MyOffersStatus.empty),
    ],
    verify: (_) {
      verify(() => repository.closeOffer(offer.id)).called(1);
    },
  );

  blocTest<MyOffersBloc, MyOffersState>(
    'keeps the list when closing fails',
    build: () {
      when(
        () => repository.listMine(),
      ).thenAnswer((_) async => Success<List<Offer>>([offer]));
      when(
        () => repository.closeOffer(offer.id),
      ).thenAnswer((_) async => FailureResult<Offer>(const ForbiddenFailure()));
      return MyOffersBloc(repository);
    },
    act: (bloc) async {
      bloc.add(const MyOffersStarted());
      await Future<void>.delayed(Duration.zero);
      bloc.add(MyOfferCloseRequested(offer.id));
    },
    expect: () => [
      const MyOffersState(status: MyOffersStatus.loading),
      MyOffersState(status: MyOffersStatus.content, offers: [offer]),
      MyOffersState(
        status: MyOffersStatus.content,
        offers: [offer],
        isClosing: true,
      ),
      MyOffersState(
        status: MyOffersStatus.content,
        offers: [offer],
        failure: const ForbiddenFailure(),
      ),
    ],
  );
}
