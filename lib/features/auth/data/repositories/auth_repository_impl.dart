import '../../../../core/error/app_failure.dart';
import '../../../../core/error/error_mapper.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../../../core/utils/logger.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../datasources/auth_remote_datasource.dart';
import '../models/login_request_dto.dart';

final class AuthRepositoryImpl implements AuthRepository {
  const AuthRepositoryImpl({
    required AuthRemoteDataSource remoteDataSource,
    required SecureStorageService secureStorage,
  })  : _remoteDataSource = remoteDataSource,
        _secureStorage = secureStorage;

  final AuthRemoteDataSource _remoteDataSource;
  final SecureStorageService _secureStorage;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    try {
      final dto = await _remoteDataSource.login(
        LoginRequestDto(email: email, password: password),
      );
      final session = dto.toEntity();

      await _secureStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );

      return session;
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<AuthSession> loginWithGoogle({required String idToken}) async {
    try {
      final dto = await _remoteDataSource.loginWithGoogle(idToken);
      final session = dto.toEntity();

      await _secureStorage.saveTokens(
        accessToken: session.accessToken,
        refreshToken: session.refreshToken,
      );

      return session;
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<AuthSession?> restoreSession() async {
    final accessToken = await _secureStorage.getAccessToken();
    final refreshToken = await _secureStorage.getRefreshToken();

    if (accessToken == null ||
        accessToken.isEmpty ||
        refreshToken == null ||
        refreshToken.isEmpty) {
      return null;
    }

    try {
      final userDto = await _remoteDataSource.getCurrentUser();
      return AuthSession(
        user: userDto.toEntity(),
        accessToken: accessToken,
        refreshToken: refreshToken,
      );
    } catch (error) {
      final failure = ErrorMapper.map(error);
      if (failure is UnauthorizedFailure) {
        await _secureStorage.clearTokens();
        return null;
      }
      rethrow;
    }
  }

  @override
  Future<AuthSession> updateDisplayName({
    required AuthSession currentSession,
    required String displayName,
  }) async {
    try {
      final userDto = await _remoteDataSource.updateDisplayName(displayName);
      return AuthSession(
        user: userDto.toEntity(),
        accessToken: currentSession.accessToken,
        refreshToken: currentSession.refreshToken,
      );
    } catch (error) {
      throw ErrorMapper.map(error);
    }
  }

  @override
  Future<void> logout() async {
    final refreshToken = await _secureStorage.getRefreshToken();
    try {
      await _remoteDataSource.logout(refreshToken);
    } catch (error, stackTrace) {
      // Best-effort remote logout; always clear local tokens so user exits cleanly.
      AppLogger.warning(
        'Remote logout failed; clearing local session anyway.',
        tag: 'AuthRepository',
        error: error,
        stackTrace: stackTrace,
      );
    } finally {
      await _secureStorage.clearTokens();
    }
  }
}
