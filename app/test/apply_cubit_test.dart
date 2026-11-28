import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/applications/domain/entities/application.dart';
import 'package:interntrack/features/applications/domain/repositories/applications_repository.dart';
import 'package:interntrack/features/applications/presentation/cubit/apply_cubit.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m3_test_data.dart';

class MockApplicationsRepository extends Mock
    implements ApplicationsRepository {}

void main() {
  late MockApplicationsRepository repository;

  setUp(() {
    repository = MockApplicationsRepository();
  });

  blocTest<ApplyCubit, ApplyState>(
    'submits an application successfully',
    build: () {
      when(
        () => repository.apply(
          offerId: 'offer-1',
          cvUrl: 'https://example.com/cv.pdf',
          coverLetter: 'Lettre',
        ),
      ).thenAnswer((_) async => Success<Application>(testApplication()));
      return ApplyCubit(repository);
    },
    act: (cubit) => cubit.submit(
      offerId: 'offer-1',
      cvUrl: 'https://example.com/cv.pdf',
      coverLetter: 'Lettre',
    ),
    expect: () => [
      const ApplyState(status: ApplyStatus.submitting),
      const ApplyState(status: ApplyStatus.success, applicationId: 'app-1'),
    ],
  );

  blocTest<ApplyCubit, ApplyState>(
    'stores server field errors from a 422 response',
    build: () {
      when(
        () => repository.apply(
          offerId: 'offer-1',
          cvUrl: 'invalid',
          coverLetter: null,
        ),
      ).thenAnswer(
        (_) async => const FailureResult<Application>(
          ValidationFailure(
            fieldErrors: <String, String>{'cvUrl': 'URL invalide'},
          ),
        ),
      );
      return ApplyCubit(repository);
    },
    act: (cubit) => cubit.submit(offerId: 'offer-1', cvUrl: 'invalid'),
    expect: () => [
      const ApplyState(status: ApplyStatus.submitting),
      const ApplyState(
        status: ApplyStatus.failure,
        failure: ValidationFailure(
          fieldErrors: <String, String>{'cvUrl': 'URL invalide'},
        ),
      ),
    ],
  );

  blocTest<ApplyCubit, ApplyState>(
    'submits an application with an uploaded cvKey',
    build: () {
      when(
        () => repository.apply(
          offerId: 'offer-1',
          cvKey: 'owner-1/uuid.pdf',
          coverLetter: null,
        ),
      ).thenAnswer((_) async => Success<Application>(testApplication()));
      return ApplyCubit(repository);
    },
    act: (cubit) => cubit.submit(offerId: 'offer-1', cvKey: 'owner-1/uuid.pdf'),
    expect: () => [
      const ApplyState(status: ApplyStatus.submitting),
      const ApplyState(status: ApplyStatus.success, applicationId: 'app-1'),
    ],
  );
}
