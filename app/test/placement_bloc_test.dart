import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:interntrack/core/errors/failure.dart';
import 'package:interntrack/features/applications/domain/entities/application.dart';
import 'package:interntrack/features/coordinator/domain/entities/placement.dart';
import 'package:interntrack/features/coordinator/domain/repositories/placement_repository.dart';
import 'package:interntrack/features/coordinator/presentation/bloc/placement_bloc.dart';
import 'package:mocktail/mocktail.dart';

import 'support/m3_test_data.dart';

class MockPlacementRepository extends Mock implements PlacementRepository {}

void main() {
  late MockPlacementRepository repository;

  setUp(() {
    repository = MockPlacementRepository();
  });

  blocTest<PlacementBloc, PlacementState>(
    'loads placement bars successfully',
    build: () {
      when(
        () => repository.getPlacements(status: null),
      ).thenAnswer((_) async => Success<List<Placement>>([testPlacement()]));
      return PlacementBloc(repository);
    },
    act: (bloc) => bloc.add(const PlacementStarted()),
    expect: () => [
      const PlacementState(status: PlacementStatus.loading),
      PlacementState(status: PlacementStatus.content, items: [testPlacement()]),
    ],
  );

  blocTest<PlacementBloc, PlacementState>(
    'filters placements by status',
    build: () {
      when(
        () => repository.getPlacements(status: ApplicationStatus.accepted),
      ).thenAnswer((_) async => Success<List<Placement>>(const <Placement>[]));
      return PlacementBloc(repository);
    },
    act: (bloc) => bloc.add(
      const PlacementStatusFilterChanged(ApplicationStatus.accepted),
    ),
    expect: () => [
      const PlacementState(
        status: PlacementStatus.loading,
        filter: ApplicationStatus.accepted,
      ),
      const PlacementState(
        status: PlacementStatus.empty,
        filter: ApplicationStatus.accepted,
      ),
    ],
  );

  blocTest<PlacementBloc, PlacementState>(
    'emits an error state when placements cannot be loaded',
    build: () {
      when(() => repository.getPlacements(status: null)).thenAnswer(
        (_) async => const FailureResult<List<Placement>>(ServerFailure()),
      );
      return PlacementBloc(repository);
    },
    act: (bloc) => bloc.add(const PlacementStarted()),
    expect: () => [
      const PlacementState(status: PlacementStatus.loading),
      const PlacementState(
        status: PlacementStatus.error,
        failure: ServerFailure(),
      ),
    ],
  );
}
