class UserModel {
  final String id;
  final String email;
  final String displayName;
  final String role;
  final String status;
  final bool mustChangePassword;
  final DateTime? lastLoginAt;

  UserModel({
    required this.id,
    required this.email,
    required this.displayName,
    required this.role,
    required this.status,
    required this.mustChangePassword,
    this.lastLoginAt,
  });

  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] ?? json['_id'] ?? '',
      email: json['email'] ?? '',
      displayName: json['displayName'] ?? '',
      role: json['role'] ?? 'student',
      status: json['status'] ?? 'active',
      mustChangePassword: json['mustChangePassword'] == true,
      lastLoginAt: json['lastLoginAt'] != null
          ? DateTime.tryParse(json['lastLoginAt'].toString())
          : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'email': email,
      'displayName': displayName,
      'role': role,
      'status': status,
      'mustChangePassword': mustChangePassword,
      'lastLoginAt': lastLoginAt?.toIso8601String(),
    };
  }
}
