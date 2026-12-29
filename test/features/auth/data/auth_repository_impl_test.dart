import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/error/app_exception.dart';
import 'package:invite_me/core/error/app_failure.dart';
import 'package:invite_me/core/storage/secure_storage_service.dart';
import 'package:invite_me/features/auth/data/datasources/auth_remote_datasource.dart';
import 'package:invite_me/features/auth/data/models/auth_session_dto.dart';
import 'package:invite_me/features/auth/data/models/login_request_dto.dart';
import 'package:invite_me/features/auth/data/repositories/auth_repository_impl.dart';

class _InMemorySecureStorage implements SecureStorageService {
  String? accessToken;
  String? refreshToken;

  @override
  Future<String?> getAccessToken() async => accessToken;

  @override
  Future<String?> getRefreshToken() async => refreshToken;

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    this.accessToken = accessToken;
    this.refreshToken = refreshToken;
  }

  @override
  Future<void> clearTokens() async {
    accessToken = null;
    refreshToken = null;
  }
}

class _FakeAuthRemoteDataSource implements AuthRemoteDataSource {
  AuthSessionDto? loginResult;
  AuthUserDto? currentUserResult;
  Object? errorToThrow;
  bool failLogout = false;

  @override
  Future<AuthSessionDto> login(LoginRequestDto request) async {
    if (errorToThrow != null) throw errorToThrow!;
    return loginResult!;
  }

  @override
  Future<AuthSessionDto> loginWithGoogle(String idToken) async {
    if (errorToThrow != null) throw errorToThrow!;
    return loginResult!;
  }

  @override
  Future<AuthUserDto> getCurrentUser() async {
    if (errorToThrow != null) throw errorToThrow!;
    return currentUserResult!;
  }

  @override
  Future<AuthUserDto> updateDisplayName(String displayName) async {
    if (errorToThrow != null) throw errorToThrow!;
    final base = currentUserResult ??
        const AuthUserDto(id: 'u1', email: 'alice@inviteme.app', fullName: '');
    return AuthUserDto(
      id: base.id,
      email: base.email,
      fullName: displayName,
    );
  }

  String? loggedOutRefreshToken;

  @override
  Future<void> logout([String? refreshToken]) async {
    loggedOutRefreshToken = refreshToken;
    if (failLogout) throw const NetworkException();
  }
}

void main() {
  late _InMemorySecureStorage storage;
  late _FakeAuthRemoteDataSource remote;
  late AuthRepositoryImpl repository;

  setUp(() {
    storage = _InMemorySecureStorage();
    remote = _FakeAuthRemoteDataSource();
    repository = AuthRepositoryImpl(
      remoteDataSource: remote,
      secureStorage: storage,
    );
  });

  group('AuthRepositoryImpl', () {
    test('login persists tokens and returns AuthSession', () async {
      remote.loginResult = const AuthSessionDto(
        user: AuthUserDto(
          id: 'u1',
          email: 'alice@inviteme.app',
          fullName: 'Alice',
        ),
        accessToken: 'acc_123',
        refreshToken: 'ref_456',
      );

      final session = await repository.login(
        email: 'alice@inviteme.app',
        password: 'password123',
      );

      expect(session.user.email, 'alice@inviteme.app');
      expect(storage.accessToken, 'acc_123');
      expect(storage.refreshToken, 'ref_456');
    });

    test('login maps data exception to AppFailure', () async {
      remote.errorToThrow = const UnauthorizedException('Sai mật khẩu');

      await expectLater(
        repository.login(email: 'alice@inviteme.app', password: 'wrong'),
        throwsA(isA<UnauthorizedFailure>()),
      );
    });

    test('restoreSession clears tokens and returns null when 401', () async {
      await storage.saveTokens(
        accessToken: 'expired',
        refreshToken: 'expired_ref',
      );
      remote.errorToThrow = const UnauthorizedException();

      final session = await repository.restoreSession();

      expect(session, isNull);
      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
    });

    test('logout still clears local tokens even if remote call fails', () async {
      await storage.saveTokens(accessToken: 'acc', refreshToken: 'ref');
      remote.failLogout = true;

      await repository.logout();

      expect(storage.accessToken, isNull);
      expect(storage.refreshToken, isNull);
    });

    test('WebLocalTokenStorageService saves, reads, and clears tokens without WebCrypto',
        () async {
      final webStorage = WebLocalTokenStorageService(null);
      expect(await webStorage.getAccessToken(), isNull);
      await webStorage.saveTokens(accessToken: 'a1', refreshToken: 'r1');
      expect(await webStorage.getAccessToken(), 'a1');
      expect(await webStorage.getRefreshToken(), 'r1');
      await webStorage.clearTokens();
      expect(await webStorage.getAccessToken(), isNull);
      expect(await webStorage.getRefreshToken(), isNull);
    });
  });
}
