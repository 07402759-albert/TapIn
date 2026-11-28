/// Who a signed-in person is, and what the app is allowed to show them.
enum UserRole {
  teacher,
  student;

  static UserRole fromWire(String? raw) {
    return UserRole.values.firstWhere(
      (UserRole role) => role.name == raw,
      orElse: () => UserRole.student,
    );
  }

  String get label => this == UserRole.teacher ? 'Teacher' : 'Student';
}

/// A profile document in `users/{uid}`.
///
/// Firebase Auth only knows the email and password; everything the UI needs
/// about a person (name, role, student number) lives in this document.
class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.name,
    required this.role,
    this.studentNumber,
  });

  final String uid;
  final String email;
  final String name;
  final UserRole role;

  /// School-issued student number. Required for students, empty for teachers.
  final String? studentNumber;

  bool get isTeacher => role == UserRole.teacher;

  /// First name for greetings; falls back to the first word of the email.
  String get firstName {
    final String trimmed = name.trim();
    if (trimmed.isEmpty) {
      return email.split('@').first;
    }
    return trimmed.split(' ').first;
  }

  factory AppUser.fromMap(String uid, Map<String, dynamic> data) {
    final String email = (data['email'] as String?) ?? '';
    final String name = (data['name'] as String?) ?? '';
    return AppUser(
      uid: uid,
      email: email,
      name: name.isEmpty ? email.split('@').first : name,
      role: UserRole.fromWire(data['role'] as String?),
      studentNumber: (data['studentNumber'] as String?)?.trim().isEmpty ?? true
          ? null
          : (data['studentNumber'] as String).trim(),
    );
  }

  Map<String, dynamic> toMap() {
    return <String, dynamic>{
      'email': email,
      'name': name,
      'role': role.name,
      'studentNumber': studentNumber,
    };
  }

  AppUser copyWith({String? name, String? studentNumber}) {
    return AppUser(
      uid: uid,
      email: email,
      name: name ?? this.name,
      role: role,
      studentNumber: studentNumber ?? this.studentNumber,
    );
  }
}
