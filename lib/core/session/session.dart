final class AuthUser {
  const AuthUser({
    required this.id,
    required this.email,
    required this.displayName,
    this.bio = '',
  });

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    return AuthUser(
      id: json['id']?.toString() ?? '',
      email: json['email']?.toString() ?? '',
      displayName:
          json['displayName']?.toString() ?? json['name']?.toString() ?? 'User',
      bio: json['bio']?.toString() ?? '',
    );
  }

  final String id;
  final String email;
  final String displayName;
  final String bio;

  String get initials {
    final parts = displayName
        .trim()
        .split(RegExp(r'\s+'))
        .where((p) => p.isNotEmpty)
        .toList();
    if (parts.isEmpty) {
      return email.isNotEmpty ? email[0].toUpperCase() : 'U';
    }
    if (parts.length == 1) {
      return parts.first[0].toUpperCase();
    }
    return (parts.first[0] + parts.last[0]).toUpperCase();
  }

  AuthUser copyWith({
    String? id,
    String? email,
    String? displayName,
    String? bio,
  }) {
    return AuthUser(
      id: id ?? this.id,
      email: email ?? this.email,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
    );
  }
}

enum SessionStatus { unknown, unauthenticated, authenticated }

final class SessionState {
  const SessionState({required this.status, this.user});

  static const unknown = SessionState(status: SessionStatus.unknown);
  static const unauthenticated = SessionState(
    status: SessionStatus.unauthenticated,
  );

  final SessionStatus status;
  final AuthUser? user;

  bool get isAuthenticated =>
      status == SessionStatus.authenticated && user != null;
}
