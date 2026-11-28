import '../../../../core/errors/failure.dart';
import '../../../../core/network/api_exception_mapper.dart';
import '../../domain/entities/interview.dart';
import '../../domain/repositories/interviews_repository.dart';
import '../datasources/applications_remote_data_source.dart';

class InterviewsRepositoryImpl implements InterviewsRepository {
  const InterviewsRepositoryImpl(this._remote);

  final InterviewsRemoteDataSource _remote;

  @override
  Future<Result<List<Interview>>> list(String applicationId) async {
    try {
      return Success<List<Interview>>(await _remote.list(applicationId));
    } catch (error) {
      return FailureResult<List<Interview>>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<Interview>> propose({
    required String applicationId,
    required DateTime scheduledAt,
    required InterviewMode mode,
    String? location,
    String? note,
  }) async {
    try {
      final interview = await _remote.propose(
        applicationId: applicationId,
        scheduledAt: scheduledAt,
        mode: mode,
        location: location,
        note: note,
      );
      return Success<Interview>(interview);
    } catch (error) {
      return FailureResult<Interview>(FailureMapper.fromError(error));
    }
  }

  @override
  Future<Result<Interview>> update({
    required String id,
    required InterviewAction action,
  }) async {
    try {
      return Success<Interview>(await _remote.update(id: id, action: action));
    } catch (error) {
      return FailureResult<Interview>(FailureMapper.fromError(error));
    }
  }
}
