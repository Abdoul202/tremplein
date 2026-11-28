import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/applications/domain/entities/application.dart';
import 'package:interntrack/features/applications/domain/entities/application_page.dart';
import 'package:interntrack/features/applications/domain/repositories/applications_repository.dart';
import 'package:interntrack/features/recruiter/presentation/bloc/pipeline_board_bloc.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m3_test_data.dart';

class MockApplicationsRepository extends Mock
    implements ApplicationsRepository {}

void main() {
  late MockApplicationsRepository repository;

  setUp(() {
    repository = MockApplicationsRepository();
  });

  blocTest<PipelineBoardBloc, PipelineBoardState>(
    'groups the company applications into ordered status columns',
    build: () {
      final applied = testApplication(id: 'app-1');
      final interview = testApplication(
        id: 'app-2',
        status: ApplicationStatus.interview,
      );
      final rejected = testApplication(
        id: 'app-3',
        status: ApplicationStatus.rejected,
      );
      when(() => repository.listCompany(page: 1, limit: 50)).thenAnswer(
        (_) async => Success<ApplicationPage>(
          ApplicationPage(
            items: [interview, applied, rejected],
            page: 1,
            limit: 50,
            total: 3,
          ),
        ),
      );
      return PipelineBoardBloc(repository);
    },
    act: (bloc) => bloc.add(const PipelineBoardStarted()),
    expect: () => [
      const PipelineBoardState(status: PipelineBoardStatus.loading),
      PipelineBoardState(
        status: PipelineBoardStatus.content,
        columns: [
          PipelineBoardColumn(
            status: ApplicationStatus.applied,
            items: [testApplication(id: 'app-1')],
          ),
          const PipelineBoardColumn(
            status: ApplicationStatus.reviewing,
            items: [],
          ),
          PipelineBoardColumn(
            status: ApplicationStatus.interview,
            items: [
              testApplication(id: 'app-2', status: ApplicationStatus.interview),
            ],
          ),
          const PipelineBoardColumn(status: ApplicationStatus.offer, items: []),
          const PipelineBoardColumn(
            status: ApplicationStatus.accepted,
            items: [],
          ),
          PipelineBoardColumn(
            status: ApplicationStatus.rejected,
            items: [
              testApplication(id: 'app-3', status: ApplicationStatus.rejected),
            ],
          ),
        ],
      ),
    ],
  );

  blocTest<PipelineBoardBloc, PipelineBoardState>(
    'flags truncation when more applications exist than fetched',
    build: () {
      when(() => repository.listCompany(page: 1, limit: 50)).thenAnswer(
        (_) async => Success<ApplicationPage>(
          ApplicationPage(
            items: [testApplication(id: 'app-1')],
            page: 1,
            limit: 50,
            total: 120,
          ),
        ),
      );
      return PipelineBoardBloc(repository);
    },
    act: (bloc) => bloc.add(const PipelineBoardStarted()),
    expect: () => [
      const PipelineBoardState(status: PipelineBoardStatus.loading),
      PipelineBoardState(
        status: PipelineBoardStatus.content,
        columns: [
          PipelineBoardColumn(
            status: ApplicationStatus.applied,
            items: [testApplication(id: 'app-1')],
          ),
          const PipelineBoardColumn(
            status: ApplicationStatus.reviewing,
            items: [],
          ),
          const PipelineBoardColumn(
            status: ApplicationStatus.interview,
            items: [],
          ),
          const PipelineBoardColumn(status: ApplicationStatus.offer, items: []),
          const PipelineBoardColumn(
            status: ApplicationStatus.accepted,
            items: [],
          ),
          const PipelineBoardColumn(
            status: ApplicationStatus.rejected,
            items: [],
          ),
        ],
        truncated: true,
      ),
    ],
  );

  blocTest<PipelineBoardBloc, PipelineBoardState>(
    'emits an error state when the board cannot be loaded',
    build: () {
      when(() => repository.listCompany(page: 1, limit: 50)).thenAnswer(
        (_) async => FailureResult<ApplicationPage>(const NetworkFailure()),
      );
      return PipelineBoardBloc(repository);
    },
    act: (bloc) => bloc.add(const PipelineBoardStarted()),
    expect: () => [
      const PipelineBoardState(status: PipelineBoardStatus.loading),
      const PipelineBoardState(
        status: PipelineBoardStatus.error,
        failure: NetworkFailure(),
      ),
    ],
  );
}
