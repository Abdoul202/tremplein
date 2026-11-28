import '../../../../core/errors/failure.dart';
import '../entities/interview.dart';

abstract interface class InterviewsRepository {
  Future<Result<List<Interview>>> list(String applicationId);

  Future<Result<Interview>> propose({
    required String applicationId,
    required DateTime scheduledAt,
    required InterviewMode mode,
    String? location,
    String? note,
  });

  Future<Result<Interview>> update({
    required String id,
    required InterviewAction action,
  });
}
