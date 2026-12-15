/// Represents a person using the app — either an admin or an intern.
///
/// This is a plain data class. It has no Firebase dependencies, so it is
/// easy to read, test, and reuse anywhere in the app.
class UserModel {
  final String id;
  final String name;
  final String email;

  /// Either 'admin' or 'intern'.
  final String role;

  /// Overall task-completion percentage (0 - 100).
  final int progressPercentage;

  const UserModel({
    required this.id,
    required this.name,
    required this.email,
    required this.role,
    this.progressPercentage = 0,
  });

  /// Builds a [UserModel] from a Firestore document's data map.
  ///
  /// Every field falls back to a sensible default so a missing field in
  /// Firestore never crashes the app.
  factory UserModel.fromJson(Map<String, dynamic> json) {
    return UserModel(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      email: json['email'] as String? ?? '',
      role: json['role'] as String? ?? 'intern',
      progressPercentage: (json['progressPercentage'] as num?)?.toInt() ?? 0,
    );
  }

  /// Converts this model into a map that can be written to Firestore.
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'email': email,
      'role': role,
      'progressPercentage': progressPercentage,
    };
  }

  /// Creates a copy of this user with only the given fields replaced.
  UserModel copyWith({
    String? id,
    String? name,
    String? email,
    String? role,
    int? progressPercentage,
  }) {
    return UserModel(
      id: id ?? this.id,
      name: name ?? this.name,
      email: email ?? this.email,
      role: role ?? this.role,
      progressPercentage: progressPercentage ?? this.progressPercentage,
    );
  }
}
