import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/applications/domain/entities/application.dart';
import 'package:interntrack/features/applications/domain/repositories/applications_repository.dart';
import 'package:interntrack/features/applications/presentation/bloc/application_detail_bloc.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m3_test_data.dart';

class MockApplicationsRepository extends Mock
    implements ApplicationsRepository {}

void main() {
  late MockApplicationsRepository repository;
  final application = testApplication();

  setUp(() {
    repository = MockApplicationsRepository();
  });

  blocTest<ApplicationDetailBloc, ApplicationDetailState>(
    'loads a detail successfully',
    build: () {
      when(
        () => repository.getById('app-1'),
      ).thenAnswer((_) async => Success<Application>(application));
      return ApplicationDetailBloc(repository);
    },
    act: (bloc) => bloc.add(const ApplicationDetailStarted('app-1')),
    expect: () => [
      const ApplicationDetailState(status: ApplicationDetailStatus.loading),
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application,
      ),
    ],
  );

  blocTest<ApplicationDetailBloc, ApplicationDetailState>(
    'emits an error state when loading fails',
    build: () {
      when(() => repository.getById('missing')).thenAnswer(
        (_) async => const FailureResult<Application>(NotFoundFailure()),
      );
      return ApplicationDetailBloc(repository);
    },
    act: (bloc) => bloc.add(const ApplicationDetailStarted('missing')),
    expect: () => [
      const ApplicationDetailState(status: ApplicationDetailStatus.loading),
      const ApplicationDetailState(
        status: ApplicationDetailStatus.error,
        failure: NotFoundFailure(),
      ),
    ],
  );

  blocTest<ApplicationDetailBloc, ApplicationDetailState>(
    'updates the status optimistically',
    build: () {
      when(
        () => repository.updateStatus(
          id: 'app-1',
          status: ApplicationStatus.reviewing,
        ),
      ).thenAnswer(
        (_) async => Success<Application>(
          application.copyWith(status: ApplicationStatus.reviewing),
        ),
      );
      return ApplicationDetailBloc(repository);
    },
    seed: () => ApplicationDetailState(
      status: ApplicationDetailStatus.content,
      application: application,
    ),
    act: (bloc) => bloc.add(
      const ApplicationStatusChangeRequested(
        id: 'app-1',
        status: ApplicationStatus.reviewing,
      ),
    ),
    expect: () => [
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application.copyWith(status: ApplicationStatus.reviewing),
        isUpdating: true,
      ),
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application.copyWith(status: ApplicationStatus.reviewing),
      ),
    ],
  );

  blocTest<ApplicationDetailBloc, ApplicationDetailState>(
    'rolls back the optimistic status on rejection',
    build: () {
      when(
        () => repository.updateStatus(
          id: 'app-1',
          status: ApplicationStatus.accepted,
        ),
      ).thenAnswer(
        (_) async => const FailureResult<Application>(ForbiddenFailure()),
      );
      return ApplicationDetailBloc(repository);
    },
    seed: () => ApplicationDetailState(
      status: ApplicationDetailStatus.content,
      application: application,
    ),
    act: (bloc) => bloc.add(
      const ApplicationStatusChangeRequested(
        id: 'app-1',
        status: ApplicationStatus.accepted,
      ),
    ),
    expect: () => [
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application.copyWith(status: ApplicationStatus.accepted),
        isUpdating: true,
      ),
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application,
        failure: const ForbiddenFailure(),
      ),
    ],
  );

  blocTest<ApplicationDetailBloc, ApplicationDetailState>(
    'downloads the CV and exposes the file path',
    build: () {
      when(
        () => repository.downloadCv(application),
      ).thenAnswer((_) async => const Success<String>('/tmp/cv-file.pdf'));
      return ApplicationDetailBloc(repository);
    },
    seed: () => ApplicationDetailState(
      status: ApplicationDetailStatus.content,
      application: application,
    ),
    act: (bloc) => bloc.add(ApplicationCvDownloadRequested(application)),
    expect: () => [
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application,
        isDownloadingCv: true,
      ),
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application,
        cvMessage: '/tmp/cv-file.pdf',
      ),
    ],
  );

  blocTest<ApplicationDetailBloc, ApplicationDetailState>(
    'emits a failure when the CV download fails',
    build: () {
      when(
        () => repository.downloadCv(application),
      ).thenAnswer((_) async => const FailureResult<String>(NotFoundFailure()));
      return ApplicationDetailBloc(repository);
    },
    seed: () => ApplicationDetailState(
      status: ApplicationDetailStatus.content,
      application: application,
    ),
    act: (bloc) => bloc.add(ApplicationCvDownloadRequested(application)),
    expect: () => [
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application,
        isDownloadingCv: true,
      ),
      ApplicationDetailState(
        status: ApplicationDetailStatus.content,
        application: application,
        failure: const NotFoundFailure(),
      ),
    ],
  );
}
