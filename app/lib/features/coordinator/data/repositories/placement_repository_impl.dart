import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_exception_mapper.dart';
import '../../../applications/domain/entities/application.dart';
import '../../domain/entities/placement.dart';
import '../../domain/repositories/placement_repository.dart';
import '../datasources/coordinator_remote_data_source.dart';

class PlacementRepositoryImpl implements PlacementRepository {
  const PlacementRepositoryImpl(this._remote);

  final CoordinatorRemoteDataSource _remote;

  @override
  Future<Result<List<Placement>>> getPlacements({
    ApplicationStatus? status,
    String? companyId,
  }) async {
    try {
      final placements = await _remote.getPlacements(
        status: status,
        companyId: companyId,
      );
      return Success<List<Placement>>(placements);
    } catch (error) {
      return FailureResult<List<Placement>>(FailureMapper.fromError(error));
    }
  }
}
