import '../../domain/entities/auth_user.dart';

class AuthUserModel extends AuthUser {
  const AuthUserModel({
    required super.id,
    required super.email,
    required super.fullName,
    required super.role,
    super.companyId,
  });

  factory AuthUserModel.fromJson(Map<String, dynamic> json) {
    final companyId = json['companyId'];
    return AuthUserModel(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      fullName: json['fullName']?.toString() ?? '',
      role: UserRole.fromValue(json['role']?.toString() ?? 'student'),
      companyId: companyId?.toString(),
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'id': id,
      'email': email,
      'fullName': fullName,
      'role': role.name,
      if (companyId != null) 'companyId': companyId,
    };
  }
}

class AuthSessionModel {
  const AuthSessionModel({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  final AuthUserModel user;
  final String accessToken;
  final String refreshToken;

  factory AuthSessionModel.fromJson(Map<String, dynamic> json) {
    final user = json['user'];
    return AuthSessionModel(
      user: user is Map<String, dynamic>
          ? AuthUserModel.fromJson(user)
          : AuthUserModel.fromJson(Map<String, dynamic>.from(user as Map)),
      accessToken: json['accessToken']?.toString() ?? '',
      refreshToken: json['refreshToken']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'user': user.toJson(),
      'accessToken': accessToken,
      'refreshToken': refreshToken,
    };
  }
}
