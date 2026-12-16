<<<<<<< HEAD
# InviteME (Flutter)

Ứng dụng di động InviteME được xây dựng theo **Feature-first Clean Architecture** kết hợp **Riverpod**, **GoRouter**, **Dio** và cấu hình đa môi trường **Flavors (`dev` / `staging` / `prod`)**.

## Kiến trúc & Cấu trúc thư mục

- `env/`: File biến môi trường JSON (`dev.json`, `staging.json`, `prod.json`, `env.example.json`).
- `lib/main_dev.dart`, `lib/main_staging.dart`, `lib/main_prod.dart`: Entrypoint theo từng flavor.
- `lib/bootstrap.dart` & `lib/app.dart`: Khởi tạo lỗi toàn cục, `SharedPreferences`, `ProviderScope`, Theme và Flavor Banner.
- `lib/core/`:
  - `config/`: `AppFlavor`, `EnvConfig` (`--dart-define-from-file`).
  - `constants/`: `ApiEndpoints`, `StorageKeys`.
  - `error/`: `AppException` (Data), `AppFailure` (sealed Domain/UI), `ErrorMapper`.
  - `network/`: `Dio` client, `ApiResponse`, `AuthInterceptor` (`QueuedInterceptor` khóa và tự động refresh token khi gặp 401), `LoggingInterceptor`.
  - `router/`: `GoRouter` tích hợp Auth Guard (`redirect`).
  - `storage/`: `SecureStorageService` (token) & `LocalStorageService`.
  - `theme/`: `AppColors`, `AppSpacing`, `AppTypography`, `AppTheme` (Light/Dark).
  - `utils/`: `AppLogger`, `Validators`, `BuildContextX`.
- `lib/shared/`: Domain entities & reusable widgets (`AsyncValueWidget`, `AppButton`, `AppTextField`).
- `lib/features/<feature>/`: Mỗi feature độc lập với 3 tầng `data/`, `domain/`, `presentation/`.

## Chạy ứng dụng theo Flavor

```bash
# Development
flutter run --flavor dev -t lib/main_dev.dart --dart-define-from-file=env/dev.json

# Staging
flutter run --flavor staging -t lib/main_staging.dart --dart-define-from-file=env/staging.json

# Production
flutter run --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/prod.json
```

> Bạn cũng có thể chạy trực tiếp từ VS Code Run & Debug qua `.vscode/launch.json`.

## Build Release

```bash
# APK Staging
flutter build apk --flavor staging -t lib/main_staging.dart --dart-define-from-file=env/staging.json

# AppBundle Production
flutter build appbundle --flavor prod -t lib/main_prod.dart --dart-define-from-file=env/prod.json
```

## Kiểm tra chất lượng mã nguồn

```bash
flutter analyze
flutter test
```

## Tùy chọn mở rộng Code Generation (khi có kết nối pub.dev)

Nếu muốn bổ sung `riverpod_generator`, `freezed`, `json_serializable` và `mocktail`:

```bash
flutter pub add riverpod_annotation freezed_annotation json_annotation
flutter pub add -d build_runner riverpod_generator freezed json_serializable riverpod_lint custom_lint mocktail
dart run build_runner watch --delete-conflicting-outputs
```
=======
# Mobile_InviteMe
Mobile application for InviteMe wedding invitation and guest management platform.
>>>>>>> ff1cfa0bc53c99ed75b1fdfcf3a5659e8c46b66c
