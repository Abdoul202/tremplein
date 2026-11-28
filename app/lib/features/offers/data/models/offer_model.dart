import '../../domain/entities/offer.dart';

class OfferModel extends Offer {
  const OfferModel({
    required super.id,
    required super.companyId,
    required super.companyName,
    required super.title,
    required super.field,
    required super.city,
    required super.durationMonths,
    required super.description,
    required super.status,
    super.createdAt,
  });

  factory OfferModel.fromJson(Map<String, dynamic> json) {
    final createdAt = json['createdAt'];
    return OfferModel(
      id: json['id']?.toString() ?? '',
      companyId: json['companyId']?.toString() ?? '',
      companyName: json['companyName']?.toString() ?? '',
      title: json['title']?.toString() ?? '',
      field: json['field']?.toString() ?? '',
      city: json['city']?.toString() ?? '',
      durationMonths: (json['durationMonths'] as num?)?.toInt() ?? 0,
      description: json['description']?.toString() ?? '',
      status: OfferStatus.fromValue(json['status']?.toString() ?? 'published'),
      createdAt: createdAt == null
          ? null
          : DateTime.tryParse(createdAt.toString()),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'companyId': companyId,
      'companyName': companyName,
      'title': title,
      'field': field,
      'city': city,
      'durationMonths': durationMonths,
      'description': description,
      'status': status.name,
      if (createdAt != null) 'createdAt': createdAt!.toIso8601String(),
    };
  }
}
