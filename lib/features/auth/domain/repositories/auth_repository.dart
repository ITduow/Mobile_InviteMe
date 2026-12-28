import '../entities/auth_session.dart';

abstract interface class AuthRepository {
  Future<AuthSession> login({
    required String email,
    required String password,
  });

  Future<AuthSession> loginWithGoogle({
    required String idToken,
  });

  /// Restores an existing authenticated session from secure storage + profile API.
  /// Returns `null` when no valid session exists.
  Future<AuthSession?> restoreSession();

  Future<AuthSession> updateDisplayName({
    required AuthSession currentSession,
    required String displayName,
  });

  Future<void> logout();
}
