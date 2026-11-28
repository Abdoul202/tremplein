import 'package:equatable/equatable.dart';

import '../../../applications/domain/entities/application.dart';

class Placement extends Equatable {
  const Placement({
    required this.companyId,
    required this.companyName,
    required this.status,
    required this.count,
  });

  final String companyId;
  final String companyName;
  final ApplicationStatus status;
  final int count;

  @override
  List<Object?> get props => [companyId, companyName, status, count];
}
