/// The logged-in user's profile, one row of `users` with the department
/// name from `departments`.
class UserProfile {
  final String username;
  final String email;

  /// Optional display name the user chose. Null when not set.
  final String? fullName;
  final String? phone;
  final String? studentId;
  final int? departmentId;
  final String? departmentName;

  /// Path of the profile picture in the public `avatars` bucket
  /// (`<user_id>/<file>`), from `users.avatar_url`. Null when the user
  /// has not set one. Use `avatarPublicUrl` to get an address.
  final String? avatarPath;

  const UserProfile({
    required this.username,
    required this.email,
    this.fullName,
    this.phone,
    this.studentId,
    this.departmentId,
    this.departmentName,
    this.avatarPath,
  });

  /// The name to show for this person: the full name when there is one,
  /// otherwise the username.
  String get displayName {
    final name = fullName?.trim();
    return (name != null && name.isNotEmpty) ? name : username;
  }

  /// True when the profile has what registering requires: a student ID
  /// and a department (checked again by the database on every
  /// registration).
  bool get isComplete =>
      (studentId?.trim().isNotEmpty ?? false) && departmentId != null;

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    final department = map['departments'] as Map<String, dynamic>?;
    return UserProfile(
      username: map['username'] as String,
      email: map['email'] as String,
      fullName: map['full_name'] as String?,
      phone: map['phone'] as String?,
      studentId: map['student_id'] as String?,
      departmentId: map['department_id'] as int?,
      departmentName: department?['department_name'] as String?,
      avatarPath: map['avatar_url'] as String?,
    );
  }
}