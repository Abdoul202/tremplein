import 'package:equatable/equatable.dart';

enum AccountType {
  student,
  recruiter;

  String get label {
    return this == AccountType.student ? 'Étudiant' : 'Recruteur';
  }
}

enum UserRole {
  student,
  recruiter,
  coordinator;

  static UserRole fromValue(String value) {
    return UserRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => UserRole.student,
    );
  }

  String get label {
    switch (this) {
      case UserRole.student:
        return 'Étudiant';
      case UserRole.recruiter:
        return 'Recruteur';
      case UserRole.coordinator:
        return 'Coordinateur';
    }
  }
}

class AuthUser extends Equatable {
  const AuthUser({
    required this.id,
    required this.email,
    required this.fullName,
    required this.role,
    this.companyId,
  });

  final String id;
  final String email;
  final String fullName;
  final UserRole role;
  final String? companyId;

  @override
  List<Object?> get props => [id, email, fullName, role, companyId];
}
