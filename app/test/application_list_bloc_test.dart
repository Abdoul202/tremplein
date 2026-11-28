import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/applications/domain/entities/application.dart';
import 'package:interntrack/features/applications/domain/entities/application_page.dart';
import 'package:interntrack/features/applications/domain/repositories/applications_repository.dart';
import 'package:interntrack/features/applications/presentation/bloc/application_list_bloc.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m3_test_data.dart';

class MockApplicationsRepository extends Mock
    implements ApplicationsRepository {}

void main() {
  late MockApplicationsRepository repository;

  setUp(() {
    repository = MockApplicationsRepository();
  });

  blocTest<ApplicationListBloc, ApplicationListState>(
    'loads the first page successfully',
    build: () {
      when(
        () => repository.listMine(page: 1, limit: 20, status: null),
      ).thenAnswer(
        (_) async => Success<ApplicationPage>(testApplicationPage()),
      );
      return ApplicationListBloc(repository);
    },
    act: (bloc) => bloc.add(const ApplicationListStarted()),
    expect: () => [
      const ApplicationListState(status: ApplicationListStatus.loading),
      ApplicationListState(
        status: ApplicationListStatus.content,
        items: [testApplication()],
        total: 1,
      ),
    ],
  );

  blocTest<ApplicationListBloc, ApplicationListState>(
    'emits an error state on failure',
    build: () {
      when(
        () => repository.listMine(page: 1, limit: 20, status: null),
      ).thenAnswer(
        (_) async => const FailureResult<ApplicationPage>(NetworkFailure()),
      );
      return ApplicationListBloc(repository);
    },
    act: (bloc) => bloc.add(const ApplicationListStarted()),
    expect: () => [
      const ApplicationListState(status: ApplicationListStatus.loading),
      const ApplicationListState(
        status: ApplicationListStatus.error,
        failure: NetworkFailure(),
      ),
    ],
  );

  blocTest<ApplicationListBloc, ApplicationListState>(
    'filters by status',
    build: () {
      when(
        () => repository.listMine(
          page: 1,
          limit: 20,
          status: ApplicationStatus.interview,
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
      return ApplicationListBloc(repository);
    },
    act: (bloc) => bloc.add(
      const ApplicationListStatusFilterChanged(ApplicationStatus.interview),
    ),
    expect: () => [
      const ApplicationListState(
        status: ApplicationListStatus.loading,
        filter: ApplicationStatus.interview,
      ),
      const ApplicationListState(
        status: ApplicationListStatus.empty,
        filter: ApplicationStatus.interview,
      ),
    ],
  );

  blocTest<ApplicationListBloc, ApplicationListState>(
    'drops duplicate next-page events while a page is loading',
    build: () {
      when(
        () => repository.listMine(page: 1, limit: 20, status: null),
      ).thenAnswer(
        (_) async => Success<ApplicationPage>(testApplicationPage(total: 21)),
      );
      when(
        () => repository.listMine(page: 2, limit: 20, status: null),
      ).thenAnswer(
        (_) async => Success<ApplicationPage>(
          testApplicationPage(
            items: [testApplication(id: 'app-2')],
            page: 2,
            total: 21,
          ),
        ),
      );
      return ApplicationListBloc(repository);
    },
    act: (bloc) async {
      bloc.add(const ApplicationListStarted());
      await Future<void>.delayed(const Duration(milliseconds: 10));
      bloc.add(const ApplicationListLoadNextPage());
      bloc.add(const ApplicationListLoadNextPage());
      await Future<void>.delayed(const Duration(milliseconds: 50));
    },
    expect: () => [
      const ApplicationListState(status: ApplicationListStatus.loading),
      ApplicationListState(
        status: ApplicationListStatus.content,
        items: [testApplication()],
        total: 21,
      ),
      ApplicationListState(
        status: ApplicationListStatus.content,
        items: [testApplication()],
        total: 21,
        isLoadingMore: true,
      ),
      ApplicationListState(
        status: ApplicationListStatus.content,
        items: [
          testApplication(),
          testApplication(id: 'app-2'),
        ],
        page: 2,
        total: 21,
      ),
    ],
    verify: (_) {
      verify(
        () => repository.listMine(page: 2, limit: 20, status: null),
      ).called(1);
    },
  );
}
