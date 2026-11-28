import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/offers/domain/entities/offer.dart';
import 'package:interntrack/features/offers/domain/repositories/offers_repository.dart';
import 'package:interntrack/features/offers/presentation/cubit/offer_detail_cubit.dart';
import 'package:interntrack/features/offers/presentation/cubit/offer_detail_state.dart';
import 'package:mocktail/mocktail.dart';

import 'support/test_data.dart';

class MockOffersRepository extends Mock implements OffersRepository {}

void main() {
  late MockOffersRepository repository;

  setUp(() {
    repository = MockOffersRepository();
  });

  blocTest<OfferDetailCubit, OfferDetailState>(
    'loads an offer successfully',
    build: () {
      when(
        () => repository.getOfferById('offer-1'),
      ).thenAnswer((_) async => Success<Offer>(testOffer()));
      return OfferDetailCubit(offersRepository: repository);
    },
    act: (cubit) => cubit.load('offer-1'),
    expect: () => [
      const OfferDetailState(status: OfferDetailStatus.loading),
      OfferDetailState(status: OfferDetailStatus.content, offer: testOffer()),
    ],
  );

  blocTest<OfferDetailCubit, OfferDetailState>(
    'emits an error state when the offer is missing',
    build: () {
      when(
        () => repository.getOfferById('missing'),
      ).thenAnswer((_) async => const FailureResult<Offer>(NotFoundFailure()));
      return OfferDetailCubit(offersRepository: repository);
    },
    act: (cubit) => cubit.load('missing'),
    expect: () => [
      const OfferDetailState(status: OfferDetailStatus.loading),
      const OfferDetailState(
        status: OfferDetailStatus.error,
        failure: NotFoundFailure(),
      ),
    ],
  );
}
