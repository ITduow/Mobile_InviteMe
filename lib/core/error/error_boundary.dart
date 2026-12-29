import 'dart:collection';

import 'package:flutter/material.dart';

/// Scrubs JWTs, invitation tokens, email addresses, and phone numbers
/// before recording any diagnostic message locally.
String scrubSensitiveData(String input) {
  var out = input;
  // Bearer tokens & JWTs
  out = out.replaceAll(
    RegExp(r'Bearer\s+[A-Za-z0-9\-._~+/]+=*', caseSensitive: false),
    'Bearer [REDACTED]',
  );
  out = out.replaceAll(
    RegExp(r'eyJ[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+\.[A-Za-z0-9_\-]+'),
    '[JWT_REDACTED]',
  );
  // Invitation URL tokens
  out = out.replaceAll(
    RegExp(r'(/invite/|/i/)([A-Za-z0-9_\-]{6,})', caseSensitive: false),
    r'$1[TOKEN_REDACTED]',
  );
  // Emails
  out = out.replaceAll(
    RegExp(r'[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}'),
    '[EMAIL_REDACTED]',
  );
  // Phone numbers (9-12 consecutive digits, optional +84)
  out = out.replaceAll(
    RegExp(r'(\+84|0)[0-9]{8,10}'),
    '[PHONE_REDACTED]',
  );
  return out;
}

final class DiagnosticLogEntry {
  const DiagnosticLogEntry({
    required this.timestamp,
    required this.source,
    required this.message,
  });

  final DateTime timestamp;
  final String source;
  final String message;
}

/// Fixed-size in-memory ring buffer storing recent sanitized runtime errors
/// for field troubleshooting without ever persisting PII or auth tokens.
final class DiagnosticLogBuffer {
  DiagnosticLogBuffer({this.maxEntries = 50});

  static final DiagnosticLogBuffer instance = DiagnosticLogBuffer();

  final int maxEntries;
  final ListQueue<DiagnosticLogEntry> _entries = ListQueue<DiagnosticLogEntry>();

  List<DiagnosticLogEntry> get entries => List.unmodifiable(_entries);

  void record({
    required String source,
    required Object error,
  }) {
    final sanitized = scrubSensitiveData(error.toString());
    final clipped =
        sanitized.length > 400 ? '${sanitized.substring(0, 400)}…' : sanitized;
    if (_entries.length >= maxEntries) {
      _entries.removeFirst();
    }
    _entries.addLast(
      DiagnosticLogEntry(
        timestamp: DateTime.now().toUtc(),
        source: source,
        message: clipped,
      ),
    );
  }

  void clear() => _entries.clear();
}

/// Graceful Pure-White error fallback replacing Flutter's raw red/grey crash box.
class AppErrorFallbackWidget extends StatelessWidget {
  const AppErrorFallbackWidget({
    super.key,
    this.details,
  });

  final FlutterErrorDetails? details;

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Material(
        color: const Color(0xFFFFFFFF),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 340),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFF7F7F9),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: const Color(0xFFECECEF)),
                ),
                child: const Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 32,
                      color: Color(0xFFC9335A),
                    ),
                    SizedBox(height: 12),
                    Text(
                      'Đã xảy ra sự cố hiển thị',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF111114),
                      ),
                    ),
                    SizedBox(height: 6),
                    Text(
                      'Vui lòng quay lại hoặc kéo xuống để tải lại màn hình.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13,
                        height: 1.45,
                        color: Color(0xFF71717A),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
