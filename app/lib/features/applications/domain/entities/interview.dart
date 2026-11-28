import 'package:equatable/equatable.dart';

enum InterviewMode {
  remote,
  onsite;

  static InterviewMode fromValue(String value) {
    return InterviewMode.values.firstWhere(
      (mode) => mode.name == value,
      orElse: () => InterviewMode.remote,
    );
  }

  String get label => this == InterviewMode.remote ? 'À distance' : 'Sur site';
}

enum InterviewStatus {
  proposed,
  confirmed,
  declined,
  cancelled;

  static InterviewStatus fromValue(String value) {
    return InterviewStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => InterviewStatus.proposed,
    );
  }

  String get label {
    return switch (this) {
      InterviewStatus.proposed => 'Proposé',
      InterviewStatus.confirmed => 'Confirmé',
      InterviewStatus.declined => 'Refusé',
      InterviewStatus.cancelled => 'Annulé',
    };
  }
}

enum InterviewAction {
  confirmed,
  declined,
  cancelled;

  String get label {
    return switch (this) {
      InterviewAction.confirmed => 'Confirmer',
      InterviewAction.declined => 'Refuser',
      InterviewAction.cancelled => 'Annuler',
    };
  }
}

class Interview extends Equatable {
  const Interview({
    required this.id,
    required this.applicationId,
    required this.companyId,
    required this.scheduledAt,
    required this.mode,
    this.location,
    this.note,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String applicationId;
  final String companyId;
  final DateTime scheduledAt;
  final InterviewMode mode;
  final String? location;
  final String? note;
  final InterviewStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  Interview copyWith({InterviewStatus? status}) {
    return Interview(
      id: id,
      applicationId: applicationId,
      companyId: companyId,
      scheduledAt: scheduledAt,
      mode: mode,
      location: location,
      note: note,
      status: status ?? this.status,
      createdAt: createdAt,
      updatedAt: updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    applicationId,
    companyId,
    scheduledAt,
    mode,
    location,
    note,
    status,
    createdAt,
    updatedAt,
  ];
}
