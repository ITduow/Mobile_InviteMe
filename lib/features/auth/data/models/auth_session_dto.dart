import '../../domain/entities/auth_session.dart';
import '../../domain/entities/auth_user.dart';

final class AuthUserDto {
  const AuthUserDto({
    required this.id,
    required this.email,
    required this.fullName,
  });

  factory AuthUserDto.fromJson(Map<String, dynamic> json) {
    return AuthUserDto(
      id: (json['id'] ?? '').toString(),
      email: (json['email'] ?? '').toString(),
      fullName: (json['displayName'] ??
              json['fullName'] ??
              json['full_name'] ??
              json['name'] ??
              '')
          .toString(),
    );
  }

  final String id;
  final String email;
  final String fullName;

  AuthUser toEntity() => AuthUser(
        id: id,
        email: email,
        fullName: fullName,
      );
}

final class AuthSessionDto {
  const AuthSessionDto({
    required this.user,
    required this.accessToken,
    required this.refreshToken,
  });

  factory AuthSessionDto.fromJson(Map<String, dynamic> json) {
    final rawUser = json['user'];
    final userDto = rawUser is Map<String, dynamic>
        ? AuthUserDto.fromJson(rawUser)
        : AuthUserDto.fromJson(json);

    return AuthSessionDto(
      user: userDto,
      accessToken: (json['accessToken'] ?? json['access_token'] ?? '').toString(),
      refreshToken:
          (json['refreshToken'] ?? json['refresh_token'] ?? '').toString(),
    );
  }

  final AuthUserDto user;
  final String accessToken;
  final String refreshToken;

  AuthSession toEntity() => AuthSession(
        user: user.toEntity(),
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
}
