import '../../domain/entities/application.dart';

class ApplicationModel extends Application {
  const ApplicationModel({
    required super.id,
    required super.offerId,
    required super.companyId,
    required super.studentId,
    required super.offerTitle,
    required super.companyName,
    required super.studentFullName,
    required super.cvUrl,
    super.cvKey,
    super.coverLetter,
    required super.status,
    required super.createdAt,
    required super.updatedAt,
  });

  factory ApplicationModel.fromJson(Map<String, dynamic> json) {
    return ApplicationModel(
      id: _text(json['id']),
      offerId: _text(json['offerId']),
      companyId: _text(json['companyId']),
      studentId: _text(json['studentId']),
      offerTitle: _text(json['offerTitle']),
      companyName: _text(json['companyName']),
      studentFullName: _text(json['studentFullName']),
      cvUrl: _text(json['cvUrl']),
      cvKey: json['cvKey']?.toString(),
      coverLetter: json['coverLetter']?.toString(),
      status: ApplicationStatus.fromValue(_text(json['status'])),
      createdAt: _date(json['createdAt']),
      updatedAt: _date(json['updatedAt']),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'offerId': offerId,
      'companyId': companyId,
      'studentId': studentId,
      'offerTitle': offerTitle,
      'companyName': companyName,
      'studentFullName': studentFullName,
      'cvUrl': cvUrl,
      'cvKey': ?cvKey,
      'coverLetter': ?coverLetter,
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
