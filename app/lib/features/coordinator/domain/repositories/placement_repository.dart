import '../../../../core/errors/failure.dart';
import '../../../applications/domain/entities/application.dart';
import '../entities/placement.dart';

abstract interface class PlacementRepository {
  Future<Result<List<Placement>>> getPlacements({
    ApplicationStatus? status,
    String? companyId,
  });
}
