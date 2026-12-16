import 'main_dev.dart' as dev;

/// Default entrypoint falls back to [AppFlavor.dev].
/// Prefer explicit flavor targets:
/// `flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=env/dev.json`
Future<void> main() => dev.main();
