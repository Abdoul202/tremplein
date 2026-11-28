import '../../../applications/domain/entities/application.dart';
import '../../domain/entities/placement.dart';

class PlacementModel extends Placement {
  const PlacementModel({
    required super.companyId,
    required super.companyName,
    required super.status,
    required super.count,
  });

  factory PlacementModel.fromJson(Map<String, dynamic> json) {
    return PlacementModel(
      companyId: _text(json['companyId']),
      companyName: _text(json['companyName']),
      status: ApplicationStatus.fromValue(_text(json['status'])),
      count: _int(json['count']),
    );
  }

  static String _text(Object? value) => value?.toString() ?? '';

  static int _int(Object? value) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }
}
