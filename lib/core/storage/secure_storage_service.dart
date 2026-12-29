import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../constants/storage_keys.dart';
import 'local_storage_service.dart';

/// Abstraction over secure key-value storage (Keychain / Keystore).
abstract interface class SecureStorageService {
  Future<String?> getAccessToken();
  Future<String?> getRefreshToken();
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  });
  Future<void> clearTokens();
}

final class FlutterSecureStorageService implements SecureStorageService {
  FlutterSecureStorageService(this._storage);

  final FlutterSecureStorage _storage;

  @override
  Future<String?> getAccessToken() async {
    try {
      return await _storage.read(key: StorageKeys.accessToken);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<String?> getRefreshToken() async {
    try {
      return await _storage.read(key: StorageKeys.refreshToken);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    await Future.wait([
      _storage.write(key: StorageKeys.accessToken, value: accessToken),
      _storage.write(key: StorageKeys.refreshToken, value: refreshToken),
    ]);
  }

  @override
  Future<void> clearTokens() async {
    try {
      await Future.wait([
        _storage.delete(key: StorageKeys.accessToken),
        _storage.delete(key: StorageKeys.refreshToken),
      ]);
    } catch (_) {
      // Ignore corrupted keystore/webcrypto entries during clear.
    }
  }
}

/// Web-safe token storage avoiding browser WebCrypto `OperationError` crashes
/// when keys are cleared or accessed across local dev restarts.
final class WebLocalTokenStorageService implements SecureStorageService {
  WebLocalTokenStorageService(this._local);

  final LocalStorageService? _local;
  String? _memAccess;
  String? _memRefresh;

  @override
  Future<String?> getAccessToken() async {
    return _local?.getString(StorageKeys.accessToken) ?? _memAccess;
  }

  @override
  Future<String?> getRefreshToken() async {
    return _local?.getString(StorageKeys.refreshToken) ?? _memRefresh;
  }

  @override
  Future<void> saveTokens({
    required String accessToken,
    required String refreshToken,
  }) async {
    _memAccess = accessToken;
    _memRefresh = refreshToken;
    await _local?.setString(StorageKeys.accessToken, accessToken);
    await _local?.setString(StorageKeys.refreshToken, refreshToken);
  }

  @override
  Future<void> clearTokens() async {
    _memAccess = null;
    _memRefresh = null;
    await _local?.remove(StorageKeys.accessToken);
    await _local?.remove(StorageKeys.refreshToken);
  }
}

final secureStorageProvider = Provider<SecureStorageService>((ref) {
  if (kIsWeb) {
    LocalStorageService? local;
    try {
      local = ref.watch(localStorageProvider);
    } catch (_) {
      local = null;
    }
    return WebLocalTokenStorageService(local);
  }

  const storage = FlutterSecureStorage(
    aOptions: AndroidOptions(encryptedSharedPreferences: true),
  );
  return FlutterSecureStorageService(storage);
});
