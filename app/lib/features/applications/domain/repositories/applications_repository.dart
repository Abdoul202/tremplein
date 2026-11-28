import '../../../../core/errors/failure.dart';
import '../entities/application.dart';
import '../entities/application_page.dart';

abstract interface class ApplicationsRepository {
  Future<Result<Application>> apply({
    required String offerId,
    String? cvUrl,
    String? cvKey,
    String? coverLetter,
  });

  Future<Result<ApplicationPage>> listMine({
    required int page,
    required int limit,
    ApplicationStatus? status,
  });

  Future<Result<ApplicationPage>> listCompany({
    required int page,
    required int limit,
    ApplicationStatus? status,
  });

  Future<Result<Application>> getById(String id);

  Future<Result<Application>> updateStatus({
    required String id,
    required ApplicationStatus status,
  });

  Future<Result<String>> downloadCv(Application application);
}
