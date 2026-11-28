import 'package:equatable/equatable.dart';

enum ApplicationStatus {
  applied,
  reviewing,
  interview,
  offer,
  accepted,
  rejected;

  static ApplicationStatus fromValue(String value) {
    return ApplicationStatus.values.firstWhere(
      (status) => status.name == value,
      orElse: () => ApplicationStatus.applied,
    );
  }

  String get label {
    return switch (this) {
      ApplicationStatus.applied => 'Candidature envoyée',
      ApplicationStatus.reviewing => 'En cours d’examen',
      ApplicationStatus.interview => 'Entretien',
      ApplicationStatus.offer => 'Offre',
      ApplicationStatus.accepted => 'Acceptée',
      ApplicationStatus.rejected => 'Refusée',
    };
  }

  /// Verb-first label used on recruiter action buttons.
  String get actionLabel {
    return switch (this) {
      ApplicationStatus.applied => 'Remettre en envoi',
      ApplicationStatus.reviewing => 'Passer en examen',
      ApplicationStatus.interview => 'Inviter en entretien',
      ApplicationStatus.offer => 'Faire une offre',
      ApplicationStatus.accepted => 'Accepter',
      ApplicationStatus.rejected => 'Refuser',
    };
  }

  List<ApplicationStatus> get allowedTransitions {
    return switch (this) {
      ApplicationStatus.applied => const [
        ApplicationStatus.reviewing,
        ApplicationStatus.interview,
        ApplicationStatus.rejected,
      ],
      ApplicationStatus.reviewing => const [
        ApplicationStatus.interview,
        ApplicationStatus.offer,
        ApplicationStatus.rejected,
      ],
      ApplicationStatus.interview => const [
        ApplicationStatus.reviewing,
        ApplicationStatus.offer,
        ApplicationStatus.rejected,
      ],
      ApplicationStatus.offer => const [
        ApplicationStatus.accepted,
        ApplicationStatus.rejected,
        ApplicationStatus.reviewing,
      ],
      ApplicationStatus.accepted => const [],
      ApplicationStatus.rejected => const [],
    };
  }
}

class Application extends Equatable {
  const Application({
    required this.id,
    required this.offerId,
    required this.companyId,
    required this.studentId,
    required this.offerTitle,
    required this.companyName,
    required this.studentFullName,
    required this.cvUrl,
    this.cvKey,
    this.coverLetter,
    required this.status,
    required this.createdAt,
    required this.updatedAt,
  });

  final String id;
  final String offerId;
  final String companyId;
  final String studentId;
  final String offerTitle;
  final String companyName;
  final String studentFullName;
  final String cvUrl;
  final String? cvKey;
  final String? coverLetter;
  final ApplicationStatus status;
  final DateTime createdAt;
  final DateTime updatedAt;

  Application copyWith({
    String? id,
    String? offerId,
    String? companyId,
    String? studentId,
    String? offerTitle,
    String? companyName,
    String? studentFullName,
    String? cvUrl,
    String? cvKey,
    String? coverLetter,
    ApplicationStatus? status,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return Application(
      id: id ?? this.id,
      offerId: offerId ?? this.offerId,
      companyId: companyId ?? this.companyId,
      studentId: studentId ?? this.studentId,
      offerTitle: offerTitle ?? this.offerTitle,
      companyName: companyName ?? this.companyName,
      studentFullName: studentFullName ?? this.studentFullName,
      cvUrl: cvUrl ?? this.cvUrl,
      cvKey: cvKey ?? this.cvKey,
      coverLetter: coverLetter ?? this.coverLetter,
      status: status ?? this.status,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    offerId,
    companyId,
    studentId,
    offerTitle,
    companyName,
    studentFullName,
    cvUrl,
    cvKey,
    coverLetter,
    status,
    createdAt,
    updatedAt,
  ];
}
