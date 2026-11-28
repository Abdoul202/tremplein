import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/applications/domain/entities/application.dart';
import 'package:interntrack/features/applications/domain/entities/application_page.dart';
import 'package:interntrack/features/applications/domain/repositories/applications_repository.dart';
import 'package:interntrack/features/recruiter/presentation/bloc/pipeline_bloc.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m3_test_data.dart';

class MockApplicationsRepository extends Mock
    implements ApplicationsRepository {}

void main() {
  late MockApplicationsRepository repository;

  setUp(() {
    repository = MockApplicationsRepository();
  });

  blocTest<PipelineBloc, PipelineState>(
    'lists company applications',
    build: () {
      when(
        () => repository.listCompany(page: 1, limit: 20, status: null),
      ).thenAnswer(
        (_) async => Success<ApplicationPage>(testApplicationPage()),
      );
      return PipelineBloc(repository);
    },
    act: (bloc) => bloc.add(const PipelineStarted()),
    expect: () => [
      const PipelineState(status: PipelineStatus.loading),
      PipelineState(
        status: PipelineStatus.content,
        items: [testApplication()],
        total: 1,
      ),
    ],
  );

  blocTest<PipelineBloc, PipelineState>(
    'filters applications by status',
    build: () {
      when(
        () => repository.listCompany(
          page: 1,
          limit: 20,
          status: ApplicationStatus.offer,
        ),
      ).thenAnswer(
        (_) async => Success<ApplicationPage>(
          const ApplicationPage(
            items: <Application>[],
            page: 1,
            limit: 20,
            total: 0,
          ),
        ),
      );
      return PipelineBloc(repository);
    },
    act: (bloc) =>
        bloc.add(const PipelineStatusFilterChanged(ApplicationStatus.offer)),
    expect: () => [
      const PipelineState(
        status: PipelineStatus.loading,
        filter: ApplicationStatus.offer,
      ),
      const PipelineState(
        status: PipelineStatus.empty,
        filter: ApplicationStatus.offer,
      ),
    ],
  );

  blocTest<PipelineBloc, PipelineState>(
    'emits an error state on failure',
    build: () {
      when(
        () => repository.listCompany(page: 1, limit: 20, status: null),
      ).thenAnswer(
        (_) async => const FailureResult<ApplicationPage>(ServerFailure()),
      );
      return PipelineBloc(repository);
    },
    act: (bloc) => bloc.add(const PipelineStarted()),
    expect: () => [
      const PipelineState(status: PipelineStatus.loading),
      const PipelineState(
        status: PipelineStatus.error,
        failure: ServerFailure(),
      ),
    ],
  );
}
