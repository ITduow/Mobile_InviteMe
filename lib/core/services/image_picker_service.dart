import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

enum ImagePickStatus {
  picked,
  cancelled,
  unsupported,
  failed,
}

final class ImagePickResult {
  const ImagePickResult._({
    required this.status,
    this.bytes,
    this.fileName,
    this.errorMessage,
  });

  const ImagePickResult.picked({
    required Uint8List bytes,
    required String fileName,
  }) : this._(
          status: ImagePickStatus.picked,
          bytes: bytes,
          fileName: fileName,
        );

  const ImagePickResult.cancelled() : this._(status: ImagePickStatus.cancelled);

  const ImagePickResult.unsupported()
      : this._(status: ImagePickStatus.unsupported);

  const ImagePickResult.failed(String message)
      : this._(
          status: ImagePickStatus.failed,
          errorMessage: message,
        );

  final ImagePickStatus status;
  final Uint8List? bytes;
  final String? fileName;
  final String? errorMessage;
}

/// Platform-native image picker backed by Android `ACTION_GET_CONTENT` without
/// external pub dependencies.
abstract interface class ImagePickerService {
  Future<bool> isSupported();
  Future<ImagePickResult> pickImage();
}

final class MethodChannelImagePickerService implements ImagePickerService {
  MethodChannelImagePickerService({
    MethodChannel? channel,
  }) : _channel = channel ?? const MethodChannel('com.inviteme.app/media_picker');

  final MethodChannel _channel;

  @override
  Future<bool> isSupported() async {
    if (kIsWeb) return false;
    try {
      final supported = await _channel.invokeMethod<bool>('isSupported');
      return supported == true;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<ImagePickResult> pickImage() async {
    if (kIsWeb) return const ImagePickResult.unsupported();
    try {
      final raw = await _channel.invokeMapMethod<String, dynamic>('pickImage');
      if (raw == null) return const ImagePickResult.cancelled();
      final bytes = raw['bytes'];
      if (bytes is! Uint8List || bytes.isEmpty) {
        return const ImagePickResult.failed(
          'Không thể đọc dữ liệu ảnh vừa chọn.',
        );
      }
      final name = (raw['fileName'] ?? 'wedding_cover.jpg').toString().trim();
      return ImagePickResult.picked(
        bytes: bytes,
        fileName: name.isEmpty ? 'wedding_cover.jpg' : name,
      );
    } on MissingPluginException {
      return const ImagePickResult.unsupported();
    } on PlatformException catch (error) {
      return ImagePickResult.failed(
        error.message?.trim().isNotEmpty == true
            ? error.message!.trim()
            : 'Không thể chọn ảnh từ thư viện thiết bị.',
      );
    }
  }
}

final imagePickerServiceProvider = Provider<ImagePickerService>((ref) {
  return MethodChannelImagePickerService();
});
