import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../utils/vietnamese_text.dart';

enum QrImageSaveStatus { saved, unsupported, failed }

final class QrImageSaveResult extends Equatable {
  const QrImageSaveResult._({
    required this.status,
    this.savedPath,
    this.errorMessage,
  });

  const QrImageSaveResult.saved(String path)
      : this._(status: QrImageSaveStatus.saved, savedPath: path);

  const QrImageSaveResult.unsupported()
      : this._(status: QrImageSaveStatus.unsupported);

  const QrImageSaveResult.failed(String message)
      : this._(status: QrImageSaveStatus.failed, errorMessage: message);

  final QrImageSaveStatus status;
  final String? savedPath;
  final String? errorMessage;

  @override
  List<Object?> get props => [status, savedPath, errorMessage];
}

abstract interface class QrImageSaverService {
  bool get isSupported;

  Future<QrImageSaveResult> savePngToGallery({
    required Uint8List bytes,
    required String fileName,
  });
}

final class MethodChannelQrImageSaverService implements QrImageSaverService {
  const MethodChannelQrImageSaverService({
    MethodChannel? channel,
    bool? supportedOverride,
  })  : _channel = channel ?? defaultChannel,
        _supportedOverride = supportedOverride;

  static const MethodChannel defaultChannel =
      MethodChannel('com.inviteme.app/media_saver');

  final MethodChannel _channel;
  final bool? _supportedOverride;

  @override
  bool get isSupported {
    final override = _supportedOverride;
    if (override != null) return override;
    return !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android ||
            defaultTargetPlatform == TargetPlatform.iOS);
  }

  @override
  Future<QrImageSaveResult> savePngToGallery({
    required Uint8List bytes,
    required String fileName,
  }) async {
    if (bytes.isEmpty) {
      return const QrImageSaveResult.failed('Không có ảnh Vé QR để lưu.');
    }
    if (!isSupported) {
      return const QrImageSaveResult.unsupported();
    }
    try {
      final path = await _channel.invokeMethod<String>(
        'savePngToGallery',
        <String, Object>{
          'bytes': bytes,
          'fileName': fileName,
        },
      );
      if (path != null && path.trim().isNotEmpty) {
        return QrImageSaveResult.saved(path.trim());
      }
      return const QrImageSaveResult.saved('Pictures/InviteMe');
    } on MissingPluginException {
      return const QrImageSaveResult.unsupported();
    } on PlatformException catch (e) {
      return QrImageSaveResult.failed(
        e.message?.isNotEmpty == true
            ? e.message!
            : 'Không thể lưu Vé QR vào thư viện ảnh.',
      );
    } catch (_) {
      return const QrImageSaveResult.failed(
        'Không thể lưu Vé QR vào thư viện ảnh.',
      );
    }
  }
}

final qrImageSaverServiceProvider = Provider<QrImageSaverService>(
  (ref) => const MethodChannelQrImageSaverService(),
);

/// Builds a clean ASCII PNG filename for a guest's QR ticket.
String buildQrTicketFileName(String? guestName) {
  final stripped = removeDiacritics((guestName ?? '').trim())
      .replaceAll(RegExp(r'[^a-zA-Z0-9]+'), '_')
      .replaceAll(RegExp(r'^_+|_+$'), '');
  if (stripped.isEmpty) {
    return 'InviteMe_VeQR.png';
  }
  final clipped =
      stripped.length > 36 ? stripped.substring(0, 36) : stripped;
  return 'InviteMe_VeQR_$clipped.png';
}

/// Builds a Google Maps directions/location URI from explicit [mapUrl] or venue details.
Uri? buildGoogleMapsDirectionsUri({
  String? mapUrl,
  String? venueName,
  String? venueAddress,
}) {
  final explicit = mapUrl?.trim() ?? '';
  if (explicit.startsWith('http://') || explicit.startsWith('https://')) {
    return Uri.tryParse(explicit);
  }
  final parts = <String>[
    if (venueName != null && venueName.trim().isNotEmpty) venueName.trim(),
    if (venueAddress != null && venueAddress.trim().isNotEmpty)
      venueAddress.trim(),
  ];
  final destination = parts.join(', ');
  if (destination.isEmpty) return null;
  return Uri.https(
    'www.google.com',
    '/maps/dir/',
    {'api': '1', 'destination': destination},
  );
}

/// Builds a Google Calendar "Add Event" template URI for a wedding reception.
Uri? buildGoogleCalendarEventUri({
  required String weddingTitle,
  required String addressedName,
  String? receptionName,
  String? startsAtIso,
  String? venueName,
  String? venueAddress,
}) {
  final start = startsAtIso != null ? DateTime.tryParse(startsAtIso)?.toUtc() : null;
  if (start == null) return null;
  final end = start.add(const Duration(hours: 3));

  String fmt(DateTime dt) =>
      '${dt.year.toString().padLeft(4, '0')}'
      '${dt.month.toString().padLeft(2, '0')}'
      '${dt.day.toString().padLeft(2, '0')}T'
      '${dt.hour.toString().padLeft(2, '0')}'
      '${dt.minute.toString().padLeft(2, '0')}'
      '${dt.second.toString().padLeft(2, '0')}Z';

  final location = [
    if (venueName != null && venueName.trim().isNotEmpty) venueName.trim(),
    if (venueAddress != null && venueAddress.trim().isNotEmpty)
      venueAddress.trim(),
  ].join(' - ');

  final title = receptionName != null && receptionName.trim().isNotEmpty
      ? '$weddingTitle · ${receptionName.trim()}'
      : weddingTitle;

  return Uri.https('calendar.google.com', '/calendar/render', {
    'action': 'TEMPLATE',
    'text': title,
    'dates': '${fmt(start)}/${fmt(end)}',
    if (location.isNotEmpty) 'location': location,
    'details': 'Thiệp mời gửi tới $addressedName (InviteMe).',
  });
}
