import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/applications/domain/entities/interview.dart';
import 'package:interntrack/features/applications/domain/repositories/interviews_repository.dart';
import 'package:interntrack/features/recruiter/presentation/cubit/interview_cubit.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m3_test_data.dart';

class MockInterviewsRepository extends Mock implements InterviewsRepository {}

void main() {
  late MockInterviewsRepository repository;
  final scheduledAt = DateTime.utc(2026, 6, 1, 9);

  setUp(() {
    repository = MockInterviewsRepository();
  });

  blocTest<InterviewCubit, InterviewState>(
    'loads interviews successfully',
    build: () {
      when(
        () => repository.list('app-1'),
      ).thenAnswer((_) async => Success<List<Interview>>([testInterview()]));
      return InterviewCubit(repository);
    },
    act: (cubit) => cubit.load('app-1'),
    expect: () => [
      const InterviewState(status: InterviewViewStatus.loading),
      InterviewState(
        status: InterviewViewStatus.content,
        interviews: [testInterview()],
      ),
    ],
  );

  blocTest<InterviewCubit, InterviewState>(
    'emits an error state when interviews cannot be loaded',
    build: () {
      when(() => repository.list('app-1')).thenAnswer(
        (_) async => const FailureResult<List<Interview>>(NetworkFailure()),
      );
      return InterviewCubit(repository);
    },
    act: (cubit) => cubit.load('app-1'),
    expect: () => [
      const InterviewState(status: InterviewViewStatus.loading),
      const InterviewState(
        status: InterviewViewStatus.error,
        failure: NetworkFailure(),
      ),
    ],
  );

  blocTest<InterviewCubit, InterviewState>(
    'proposes an interview',
    build: () {
      when(
        () => repository.propose(
          applicationId: 'app-1',
          scheduledAt: scheduledAt,
          mode: InterviewMode.remote,
          location: null,
          note: null,
        ),
      ).thenAnswer((_) async => Success<Interview>(testInterview()));
      return InterviewCubit(repository);
    },
    act: (cubit) => cubit.propose(
      applicationId: 'app-1',
      scheduledAt: scheduledAt,
      mode: InterviewMode.remote,
    ),
    expect: () => [
      const InterviewState(isMutating: true),
      InterviewState(
        status: InterviewViewStatus.content,
        interviews: [testInterview()],
      ),
    ],
  );

  blocTest<InterviewCubit, InterviewState>(
    'keeps the content state when an interview action fails',
    build: () {
      when(
        () => repository.update(
          id: 'interview-1',
          action: InterviewAction.confirmed,
        ),
      ).thenAnswer(
        (_) async => const FailureResult<Interview>(ForbiddenFailure()),
      );
      return InterviewCubit(repository);
    },
    seed: () => InterviewState(
      status: InterviewViewStatus.content,
      interviews: [testInterview()],
    ),
    act: (cubit) =>
        cubit.update(id: 'interview-1', action: InterviewAction.confirmed),
    expect: () => [
      InterviewState(
        status: InterviewViewStatus.content,
        interviews: [testInterview()],
        isMutating: true,
      ),
      InterviewState(
        status: InterviewViewStatus.content,
        interviews: [testInterview()],
        failure: const ForbiddenFailure(),
      ),
    ],
  );
}
