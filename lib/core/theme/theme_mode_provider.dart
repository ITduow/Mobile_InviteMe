import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../constants/storage_keys.dart';
import '../storage/local_storage_service.dart';

final themeModeProvider =
    StateNotifierProvider<ThemeModeNotifier, ThemeMode>((ref) {
  LocalStorageService? storage;
  try {
    storage = ref.watch(localStorageProvider);
  } catch (_) {
    storage = null;
  }
  return ThemeModeNotifier(storage);
});

final class ThemeModeNotifier extends StateNotifier<ThemeMode> {
  ThemeModeNotifier(this._storage) : super(_load(_storage));

  final LocalStorageService? _storage;

  static ThemeMode _load(LocalStorageService? storage) {
    return switch (storage?.getString(StorageKeys.themeMode)) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  Future<void> setMode(ThemeMode mode) async {
    state = mode;
    final serialized = switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
    await _storage?.setString(StorageKeys.themeMode, serialized);
  }
}
