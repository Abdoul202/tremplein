import 'package:interntrack/features/applications/domain/entities/application.dart';
import 'package:interntrack/features/applications/domain/entities/application_page.dart';
import 'package:interntrack/features/applications/domain/entities/interview.dart';
import 'package:interntrack/features/coordinator/domain/entities/placement.dart';

final DateTime testDate = DateTime.utc(2026, 1, 15, 10);

Application testApplication({
  String id = 'app-1',
  ApplicationStatus status = ApplicationStatus.applied,
}) {
  return Application(
    id: id,
    offerId: 'offer-1',
    companyId: 'company-1',
    studentId: 'student-1',
    offerTitle: 'Stage Flutter',
    companyName: 'InternTrack Demo',
    studentFullName: 'Camille Dupont',
    cvUrl: 'https://example.com/cv.pdf',
    coverLetter: 'Lettre de motivation',
    status: status,
    createdAt: testDate,
    updatedAt: testDate,
  );
}

ApplicationPage testApplicationPage({
  List<Application>? items,
  int page = 1,
  int limit = 20,
  int total = 1,
}) {
  return ApplicationPage(
    items: items ?? <Application>[testApplication()],
    page: page,
    limit: limit,
    total: total,
  );
}

Interview testInterview({
  String id = 'interview-1',
  InterviewStatus status = InterviewStatus.proposed,
}) {
  return Interview(
    id: id,
    applicationId: 'app-1',
    companyId: 'company-1',
    scheduledAt: testDate,
    mode: InterviewMode.remote,
    location: null,
    note: null,
    status: status,
    createdAt: testDate,
    updatedAt: testDate,
  );
}

Placement testPlacement({
  ApplicationStatus status = ApplicationStatus.applied,
  int count = 3,
}) {
  return Placement(
    companyId: 'company-1',
    companyName: 'Acme',
    status: status,
    count: count,
  );
}
