import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_exception_mapper.dart';
import '../../domain/entities/application.dart';
import '../../domain/entities/application_page.dart';
import '../../domain/repositories/applications_repository.dart';
import '../datasources/applications_remote_data_source.dart';

class ApplicationsRepositoryImpl implements ApplicationsRepository {
  const ApplicationsRepositoryImpl(this._remote);

  final ApplicationsRemoteDataSource _remote;

  @override
  Future<Result<Application>> apply({
    required String offerId,
    String? cvUrl,
    String? cvKey,
    String? coverLetter,
  }) async {
    try {
      final application = await _remote.apply(
        offerId: offerId,
        cvUrl: cvUrl,
        cvKey: cvKey,
        coverLetter: coverLetter,
      );
      return Success<Application>(application);
    } catch (error) {
      return FailureResult<Application>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<ApplicationPage>> listMine({
    required int page,
    required int limit,
    ApplicationStatus? status,
  }) async {
    try {
      final result = await _remote.listMine(
        page: page,
        limit: limit,
        status: status,
      );
      return Success<ApplicationPage>(result);
    } catch (error) {
      return FailureResult<ApplicationPage>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<ApplicationPage>> listCompany({
    required int page,
    required int limit,
    ApplicationStatus? status,
  }) async {
    try {
      final result = await _remote.listCompany(
        page: page,
        limit: limit,
        status: status,
      );
      return Success<ApplicationPage>(result);
    } catch (error) {
      return FailureResult<ApplicationPage>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<Application>> getById(String id) async {
    try {
      return Success<Application>(await _remote.getById(id));
    } catch (error) {
      return FailureResult<Application>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<Application>> updateStatus({
    required String id,
    required ApplicationStatus status,
  }) async {
    try {
      final application = await _remote.updateStatus(id: id, status: status);
      return Success<Application>(application);
    } catch (error) {
      return FailureResult<Application>(FailureMapper.fromError(error));
    }
  }
}
