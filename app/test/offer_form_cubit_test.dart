import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/offers/domain/entities/offer.dart';
import 'package:interntrack/features/offers/domain/entities/offer_filters.dart';
import 'package:interntrack/features/offers/domain/repositories/offers_repository.dart';
import 'package:interntrack/features/offers/presentation/cubit/offer_form_cubit.dart';
import 'package:mocktail/mocktail.dart';

import 'support/test_data.dart';

class MockOffersRepository extends Mock implements OffersRepository {}

void main() {
  late MockOffersRepository repository;

  setUpAll(() {
    registerFallbackValue(const OfferFilters());
  });

  setUp(() {
    repository = MockOffersRepository();
  });

  const input = (
    title: 'Stage Flutter',
    field: 'Informatique',
    city: 'Paris',
    durationMonths: 6,
    description: 'Développer une application mobile Flutter.',
  );

  blocTest<OfferFormCubit, OfferFormState>(
    'publishes an offer successfully',
    build: () {
      when(
        () => repository.createOffer(
          title: input.title,
          field: input.field,
          city: input.city,
          durationMonths: input.durationMonths,
          description: input.description,
        ),
      ).thenAnswer((_) async => Success<Offer>(testOffer()));
      return OfferFormCubit(repository);
    },
    act: (cubit) => cubit.submit(
      title: input.title,
      field: input.field,
      city: input.city,
      durationMonths: input.durationMonths,
      description: input.description,
    ),
    expect: () => [
      const OfferFormState(status: OfferFormStatus.submitting),
      OfferFormState(status: OfferFormStatus.success, offer: testOffer()),
    ],
  );

  blocTest<OfferFormCubit, OfferFormState>(
    'keeps server field errors from a 422 response',
    build: () {
      const failure = ValidationFailure(
        fieldErrors: <String, String>{
          'description': 'Doit contenir au moins 10 caractères.',
        },
      );
      when(
        () => repository.createOffer(
          title: input.title,
          field: input.field,
          city: input.city,
          durationMonths: input.durationMonths,
          description: input.description,
        ),
      ).thenAnswer((_) async => FailureResult<Offer>(failure));
      return OfferFormCubit(repository);
    },
    act: (cubit) => cubit.submit(
      title: input.title,
      field: input.field,
      city: input.city,
      durationMonths: input.durationMonths,
      description: input.description,
    ),
    expect: () => [
      const OfferFormState(status: OfferFormStatus.submitting),
      const OfferFormState(
        status: OfferFormStatus.failure,
        failure: ValidationFailure(
          fieldErrors: <String, String>{
            'description': 'Doit contenir au moins 10 caractères.',
          },
        ),
      ),
    ],
  );

  blocTest<OfferFormCubit, OfferFormState>(
    'emits a failure when the publication is forbidden',
    build: () {
      when(
        () => repository.createOffer(
          title: input.title,
          field: input.field,
          city: input.city,
          durationMonths: input.durationMonths,
          description: input.description,
        ),
      ).thenAnswer((_) async => const FailureResult<Offer>(ForbiddenFailure()));
      return OfferFormCubit(repository);
    },
    act: (cubit) => cubit.submit(
      title: input.title,
      field: input.field,
      city: input.city,
      durationMonths: input.durationMonths,
      description: input.description,
    ),
    expect: () => [
      const OfferFormState(status: OfferFormStatus.submitting),
      const OfferFormState(
        status: OfferFormStatus.failure,
        failure: ForbiddenFailure(),
      ),
    ],
  );
}
