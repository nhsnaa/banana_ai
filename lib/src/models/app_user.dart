// Small app-facing profile object built from the locally cached user row.
class AppUser {
  const AppUser({
    required this.id,
    required this.name,
    required this.email,
    required this.createdAt,
  });

  final int id;
  final String name;
  final String email;
  final DateTime createdAt;

  factory AppUser.fromMap(Map<String, Object?> map) {
    return AppUser(
      id: map['user_id']! as int,
      name: map['name']! as String,
      email: map['email']! as String,
      createdAt: DateTime.parse(map['created_at']! as String),
    );
  }
}
