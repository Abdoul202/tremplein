import 'package:equatable/equatable.dart';

class OfferFilters extends Equatable {
  const OfferFilters({this.field, this.city, this.durationMonths});

  final String? field;
  final String? city;
  final int? durationMonths;

  bool get hasFilters =>
      (field != null && field!.isNotEmpty) ||
      (city != null && city!.isNotEmpty) ||
      durationMonths != null;

  String get cacheKey {
    final parts = <String>[
      if (field != null && field!.isNotEmpty) 'field:${field!}',
      if (city != null && city!.isNotEmpty) 'city:${city!}',
      if (durationMonths != null) 'dur:${durationMonths!}',
    ];
    return parts.join('|');
  }

  OfferFilters copyWith({String? field, String? city, int? durationMonths}) {
    return OfferFilters(
      field: field ?? this.field,
      city: city ?? this.city,
      durationMonths: durationMonths ?? this.durationMonths,
    );
  }

  @override
  List<Object?> get props => [field, city, durationMonths];
}
