import 'package:equatable/equatable.dart';

import 'application.dart';

class ApplicationPage extends Equatable {
  const ApplicationPage({
    required this.items,
    required this.page,
    required this.limit,
    required this.total,
  });

  final List<Application> items;
  final int page;
  final int limit;
  final int total;

  bool get hasMore => (page * limit) < total;

  @override
  List<Object?> get props => [items, page, limit, total];
}
