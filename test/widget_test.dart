import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:invite_me/app.dart';
import 'package:invite_me/core/config/app_flavor.dart';
import 'package:invite_me/core/config/env_config.dart';
import 'package:invite_me/features/auth/domain/entities/auth_session.dart';
import 'package:invite_me/features/auth/domain/repositories/auth_repository.dart';
import 'package:invite_me/features/auth/presentation/providers/auth_providers.dart';

class _UnauthenticatedAuthRepository implements AuthRepository {
  @override
  Future<AuthSession> login({
    required String email,
    required String password,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<AuthSession> loginWithGoogle({required String idToken}) {
    throw UnimplementedError();
  }

  @override
  Future<void> logout() async {}

  @override
  Future<AuthSession> updateDisplayName({
    required AuthSession currentSession,
    required String displayName,
  }) {
    throw UnimplementedError();
  }

  @override
  Future<AuthSession?> restoreSession() async => null;
}

void main() {
  testWidgets('unauthenticated app redirects to LoginScreen with clean brand title',
      (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          envConfigProvider.overrideWithValue(
            const EnvConfig(
              flavor: AppFlavor.dev,
              apiBaseUrl: 'https://api-dev.inviteme.example.com/api/v1',
              connectTimeout: Duration(seconds: 15),
              receiveTimeout: Duration(seconds: 15),
              enableNetworkLogs: true,
            ),
          ),
          authRepositoryProvider.overrideWithValue(
            _UnauthenticatedAuthRepository(),
          ),
        ],
        child: const InviteMeApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.text('InviteMe'), findsOneWidget);
    expect(find.textContaining('Dev'), findsNothing);
    expect(find.text('Đăng nhập'), findsOneWidget);
  });
}
