enum UserRole {
  student,
  technician,
  faculty,
  admin,
}

class AppUser {
  final String id;
  final String name;
  final String email;
  final String? studentOrEmployeeId;
  final UserRole role;
  final String department;
  final String token;
  final DateTime createdAt;

  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    this.studentOrEmployeeId,
    required this.role,
    required this.department,
    required this.token,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'studentOrEmployeeId': studentOrEmployeeId,
      'role': role.name,
      'department': department,
      'token': token,
      'createdAt': createdAt.toIso8601String(),
    };
  }

  factory AppUser.fromJson(Map<String, dynamic> json) {
    UserRole r = UserRole.student;
    try {
      r = UserRole.values.byName(json['role'] as String);
    } catch (_) {}

    return AppUser(
      id: json['id'] as String,
      name: json['name'] as String,
      email: json['email'] as String,
      studentOrEmployeeId: json['studentOrEmployeeId'] as String?,
      role: r,
      department: json['department'] as String? ?? 'CICT',
      token: json['token'] as String? ?? '',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
    );
  }
}
