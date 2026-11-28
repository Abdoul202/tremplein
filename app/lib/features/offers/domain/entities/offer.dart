import 'package:equatable/equatable.dart';

enum OfferStatus {
  draft,
  published,
  validated,
  closed;

  static OfferStatus fromValue(String value) {
    return OfferStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => OfferStatus.published,
    );
  }

  String get label {
    switch (this) {
      case OfferStatus.draft:
        return 'Brouillon';
      case OfferStatus.published:
        return 'Publiée';
      case OfferStatus.validated:
        return 'Validée';
      case OfferStatus.closed:
        return 'Fermée';
    }
  }
}

class Offer extends Equatable {
  const Offer({
    required this.id,
    required this.companyId,
    required this.companyName,
    required this.title,
    required this.field,
    required this.city,
    required this.durationMonths,
    required this.description,
    required this.status,
    this.createdAt,
  });

  final String id;
  final String companyId;
  final String companyName;
  final String title;
  final String field;
  final String city;
  final int durationMonths;
  final String description;
  final OfferStatus status;
  final DateTime? createdAt;

  @override
  List<Object?> get props => [
    id,
    companyId,
    companyName,
    title,
    field,
    city,
    durationMonths,
    description,
    status,
    createdAt,
  ];
}
