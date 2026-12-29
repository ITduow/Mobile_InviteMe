import 'package:flutter/material.dart';

import '../../../../../core/error/app_failure.dart';
import 'checkin_hub_palette.dart';

/// Returns true when an [AppFailure] indicates an optimistic-concurrency / version
/// conflict caused by another co-host updating seating or check-in simultaneously.
bool isVersionConflictFailure(AppFailure failure) {
  final code = (failure.code ?? '').trim().toUpperCase();
  if (code == '409' || code.contains('CONFLICT') || code.contains('VERSION')) {
    return true;
  }
  final msg = failure.message.toLowerCase();
  return msg.contains('version') ||
      msg.contains('phiên bản') ||
      msg.contains('xung đột') ||
      msg.contains('người khác') ||
      msg.contains('concurrent') ||
      msg.contains('stale');
}

/// Prompts the receptionist to reload the latest seating plan immediately
/// when a 409 / version conflict occurs across multiple check-in devices.
Future<bool> showSeatingConflictDialog(
  BuildContext context, {
  String? detailMessage,
}) async {
  final result = await showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: CheckInHubPalette.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Row(
        children: [
          Icon(
            Icons.sync_problem_rounded,
            size: 22,
            color: CheckInHubPalette.amber700,
          ),
          SizedBox(width: 8),
          Expanded(
            child: Text(
              'Sơ đồ vừa được cập nhật',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: CheckInHubPalette.gray900,
              ),
            ),
          ),
        ],
      ),
      content: Text(
        detailMessage != null && detailMessage.trim().isNotEmpty
            ? '$detailMessage\n\nMột lễ tân hoặc thiết bị khác vừa thay đổi sơ đồ. Hãy tải bản mới nhất rồi thao tác lại để tránh đè chỗ ngồi.'
            : 'Một lễ tân hoặc thiết bị khác vừa thay đổi sơ đồ chỗ ngồi. Hãy tải bản mới nhất rồi thao tác lại để tránh đè chỗ ngồi.',
        style: const TextStyle(
          fontSize: 13.5,
          height: 1.45,
          color: CheckInHubPalette.gray700,
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(false),
          child: const Text('Đóng'),
        ),
        ElevatedButton.icon(
          onPressed: () => Navigator.of(ctx).pop(true),
          style: ElevatedButton.styleFrom(
            backgroundColor: CheckInHubPalette.gray900,
            foregroundColor: CheckInHubPalette.white,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          icon: const Icon(Icons.refresh_rounded, size: 16),
          label: const Text('Tải bản mới ngay'),
        ),
      ],
    ),
  );
  return result == true;
}
