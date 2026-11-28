import 'package:interntrack/features/auth/domain/entities/auth_user.dart';
import 'package:interntrack/features/offers/domain/entities/offer.dart';

AuthUser testUser() {
  return const AuthUser(
    id: 'user-1',
    email: 'student@interntrack.local',
    fullName: 'Camille Dupont',
    role: UserRole.student,
  );
}

Offer testOffer({String id = 'offer-1', String title = 'Stage Flutter'}) {
  return Offer(
    id: id,
    companyId: 'company-1',
    companyName: 'InternTrack Demo',
    title: title,
    field: 'Informatique',
    city: 'Paris',
    durationMonths: 6,
    description: 'Développer une application mobile Flutter.',
    status: OfferStatus.published,
    createdAt: DateTime.utc(2026, 1, 15),
  );
}
