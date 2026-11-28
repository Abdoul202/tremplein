import '../../domain/entities/interview.dart';

class InterviewModel extends Interview {
  const InterviewModel({
    required super.id,
    required super.applicationId,
    required super.companyId,
    required super.scheduledAt,
    required super.mode,
    super.location,
    super.note,
    required super.status,
    required super.createdAt,
    required super.updatedAt,
  });

  factory InterviewModel.fromJson(Map<String, dynamic> json) {
    return InterviewModel(
      id: _text(json['id']),
      applicationId: _text(json['applicationId']),
      companyId: _text(json['companyId']),
      scheduledAt: _date(json['scheduledAt']),
      mode: InterviewMode.fromValue(_text(json['mode'])),
      location: json['location']?.toString(),
      note: json['note']?.toString(),
      status: InterviewStatus.fromValue(_text(json['status'])),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'applicationId': applicationId,
      'companyId': companyId,
      'scheduledAt': scheduledAt.toIso8601String(),
      'mode': mode.name,
      'location': ?location,
      'note': ?note,
      'status': status.name,
      'createdAt': createdAt.toIso8601String(),
      'updatedAt': updatedAt.toIso8601String(),
    };
  }

  static String _text(Object? value) => value?.toString() ?? '';

  static DateTime _date(Object? value) {
    if (value is String) {
      return DateTime.tryParse(value) ?? DateTime.fromMillisecondsSinceEpoch(0);
    }
    return DateTime.fromMillisecondsSinceEpoch(0);
  }
}
