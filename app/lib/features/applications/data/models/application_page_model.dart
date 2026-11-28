import '../../domain/entities/application.dart';
import '../../domain/entities/application_page.dart';
import 'application_model.dart';

class ApplicationPageModel extends ApplicationPage {
  const ApplicationPageModel({
    required super.items,
    required super.page,
    required super.limit,
    required super.total,
  });

  factory ApplicationPageModel.fromJson(Map<String, dynamic> json) {
    final rawItems = json['items'];
    final items = rawItems is List
        ? rawItems
              .whereType<Map>()
              .map(
                (item) =>
                    ApplicationModel.fromJson(Map<String, dynamic>.from(item)),
              )
              .toList(growable: false)
        : const <Application>[];

    return ApplicationPageModel(
      items: items,
      page: _int(json['page'], fallback: 1),
      limit: _int(json['limit'], fallback: 20),
      total: _int(json['total']),
    );
  }

  static int _int(Object? value, {int fallback = 0}) {
    if (value is int) {
      return value;
    }
    if (value is num) {
      return value.toInt();
    }
    return int.tryParse(value?.toString() ?? '') ?? fallback;
  }
}
