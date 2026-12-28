import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/network/dio_client.dart';
import '../../../../core/storage/secure_storage_service.dart';
import '../../data/datasources/auth_remote_datasource.dart';
import '../../data/repositories/auth_repository_impl.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/repositories/auth_repository.dart';
import '../../domain/usecases/login_usecase.dart';

final authRemoteDataSourceProvider = Provider<AuthRemoteDataSource>((ref) {
  return AuthRemoteDataSourceImpl(ref.watch(dioProvider));
});

final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepositoryImpl(
    remoteDataSource: ref.watch(authRemoteDataSourceProvider),
    secureStorage: ref.watch(secureStorageProvider),
  );
});

final loginUseCaseProvider = Provider<LoginUseCase>((ref) {
  return LoginUseCase(ref.watch(authRepositoryProvider));
});

final authSessionProvider =
    AsyncNotifierProvider<AuthSessionNotifier, AuthSession?>(
  AuthSessionNotifier.new,
);

final class AuthSessionNotifier extends AsyncNotifier<AuthSession?> {
  StreamSubscription<void>? _sessionExpiredSub;

  @override
  Future<AuthSession?> build() async {
    final controller = ref.watch(sessionExpiredControllerProvider);
    await _sessionExpiredSub?.cancel();
    _sessionExpiredSub = controller.stream.listen((_) {
      state = const AsyncData(null);
    });
    ref.onDispose(() {
      unawaited(_sessionExpiredSub?.cancel());
    });

    final repository = ref.watch(authRepositoryProvider);
    return repository.restoreSession();
  }

  void setSession(AuthSession session) {
    state = AsyncData(session);
  }

  Future<void> updateDisplayName(String displayName) async {
    final current = state.valueOrNull;
    if (current == null) return;
    final repository = ref.read(authRepositoryProvider);
    final updated = await repository.updateDisplayName(
      currentSession: current,
      displayName: displayName,
    );
    state = AsyncData(updated);
  }

  Future<void> logout() async {
    final repository = ref.read(authRepositoryProvider);
    await repository.logout();
    state = const AsyncData(null);
  }
}

final loginControllerProvider =
    AutoDisposeAsyncNotifierProvider<LoginController, void>(
  LoginController.new,
);

final class LoginController extends AutoDisposeAsyncNotifier<void> {
  @override
  FutureOr<void> build() {
    // Idle initial state.
  }

  Future<bool> submit({
    required String email,
    required String password,
  }) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final loginUseCase = ref.read(loginUseCaseProvider);
      final session = await loginUseCase(email: email, password: password);
      ref.read(authSessionProvider.notifier).setSession(session);
    });

    state = result;
    return !result.hasError;
  }

  Future<bool> submitGoogle(String idToken) async {
    state = const AsyncLoading();
    final result = await AsyncValue.guard(() async {
      final repository = ref.read(authRepositoryProvider);
      final session = await repository.loginWithGoogle(idToken: idToken);
      ref.read(authSessionProvider.notifier).setSession(session);
    });

    state = result;
    return !result.hasError;
  }
}
