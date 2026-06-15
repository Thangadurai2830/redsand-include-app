import '../../domain/entities/auth_token.dart';
import '../../domain/entities/user_role.dart';

class AuthTokenModel extends AuthToken {
  const AuthTokenModel({
    required super.accessToken,
    required super.refreshToken,
    required super.role,
    required super.expiresAt,
  });

  factory AuthTokenModel.fromJson(Map<String, dynamic> json) {
    final accessToken =
        (json['accessToken'] ?? json['access_token']) as String? ?? '';
    final refreshToken =
        (json['refreshToken'] ?? json['refresh_token']) as String? ?? '';

    if (accessToken.isEmpty || refreshToken.isEmpty) {
      throw const FormatException('Invalid token response: missing tokens');
    }

    // Login  → { data: { role }, accessToken, refreshToken }
    // Google → { user: { role }, accessToken, refreshToken }
    // Register → { data: { role }, accessToken, refreshToken }
    final rawRole = (json['role'] ??
        (json['data'] as Map<String, dynamic>?)?['role'] ??
        (json['user'] as Map<String, dynamic>?)?['role']) as String?;

    // Access token expires in 15 min (JWT expiresIn: "15m").
    // Use expires_at if provided; otherwise default to 15 min so isExpired stays accurate.
    final expiresAt = json['expires_at'] != null
        ? DateTime.parse(json['expires_at'] as String)
        : json['expiresIn'] != null
            ? DateTime.now().add(Duration(seconds: json['expiresIn'] as int))
            : DateTime.now().add(const Duration(minutes: 15));

    return AuthTokenModel(
      accessToken: accessToken,
      refreshToken: refreshToken,
      role: UserRole.values.firstWhere(
        (r) => r.name.toUpperCase() == (rawRole ?? '').toUpperCase(),
        orElse: () => UserRole.user,
      ),
      expiresAt: expiresAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'access_token': accessToken,
        'refresh_token': refreshToken,
        'role': role.name,
        'expires_at': expiresAt.toIso8601String(),
      };

  factory AuthTokenModel.fromEntity(AuthToken token) => AuthTokenModel(
        accessToken: token.accessToken,
        refreshToken: token.refreshToken,
        role: token.role,
        expiresAt: token.expiresAt,
      );
}
