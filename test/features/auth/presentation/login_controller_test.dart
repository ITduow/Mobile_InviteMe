import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/core/error/app_failure.dart';
import 'package:invite_me/features/auth/domain/entities/auth_session.dart';
import 'package:invite_me/features/auth/domain/entities/auth_user.dart';
import 'package:invite_me/features/auth/domain/repositories/auth_repository.dart';
import 'package:invite_me/features/auth/presentation/providers/auth_providers.dart';

class _FakeAuthRepository implements AuthRepository {
  AuthSession? sessionToReturn;
  AppFailure? failureToThrow;

  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) async {
    if (failureToThrow != null) throw failureToThrow!;
    return sessionToReturn!;
  }

  @override
  Future<AuthSession> loginWithGoogle({required String idToken}) async {
    if (failureToThrow != null) throw failureToThrow!;
    return sessionToReturn!;
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession> updateDisplayName({
    required AuthSession currentSession,
    required String displayName,
  }) async {
    if (failureToThrow != null) throw failureToThrow!;
    return AuthSession(
      user: AuthUser(
        id: currentSession.user.id,
        email: currentSession.user.email,
        fullName: displayName,
      ),
      accessToken: currentSession.accessToken,
      refreshToken: currentSession.refreshToken,
    );
  }

  @override
  Future<AuthSession?> restoreSession() async => null;
}

void main() {
  group('LoginController', () {
    test('updates authSessionProvider on successful login', () async {
      final fakeRepo = _FakeAuthRepository()
        ..sessionToReturn = const AuthSession(
          user: AuthUser(id: '1', email: 'dev@inviteme.app', fullName: 'Dev'),
          accessToken: 'access',
          refreshToken: 'refresh',
        );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      // Wait for initial restoreSession().
      await container.read(authSessionProvider.future);

      final success = await container
          .read(loginControllerProvider.notifier)
          .submit(email: '  DEV@inviteme.app ', password: 'secret123');

      expect(success, isTrue);
      expect(
        container.read(authSessionProvider).valueOrNull?.user.email,
        'dev@inviteme.app',
      );
    });

    test('sets AsyncError state when repository throws AppFailure', () async {
      final fakeRepo = _FakeAuthRepository()
        ..failureToThrow = const UnauthorizedFailure('Thông tin sai');

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);

      await container.read(authSessionProvider.future);

      final success = await container
          .read(loginControllerProvider.notifier)
          .submit(email: 'dev@inviteme.app', password: 'wrong');

      expect(success, isFalse);
      final state = container.read(loginControllerProvider);
      expect(state.hasError, isTrue);
      expect(state.error, isA<UnauthorizedFailure>());
    });

    test('submitGoogle updates authSessionProvider on valid Google idToken',
        () async {
      final fakeRepo = _FakeAuthRepository()
        ..sessionToReturn = const AuthSession(
          user: AuthUser(
            id: 'g1',
            email: 'couple@gmail.com',
            fullName: 'Couple Google',
          ),
          accessToken: 'google_access',
          refreshToken: 'google_refresh',
        );

      final container = ProviderContainer(
        overrides: [
          authRepositoryProvider.overrideWithValue(fakeRepo),
        ],
      );
      addTearDown(container.dispose);
      await container.read(authSessionProvider.future);

      final ok = await container
          .read(loginControllerProvider.notifier)
          .submitGoogle('fake_google_id_token');

      expect(ok, isTrue);
      expect(
        container.read(authSessionProvider).valueOrNull?.user.email,
        'couple@gmail.com',
      );
    });
  });
}
