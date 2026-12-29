import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/error/app_failure.dart';
import '../ui/app_ui_components.dart';
import '../ui/app_ui_tokens.dart';

/// Consistent handler for Riverpod [AsyncValue] states across screens,
/// using warm Editorial skeleton loading and responsive error states.
class AsyncValueWidget<T> extends StatelessWidget {
  const AsyncValueWidget({
    required this.value,
    required this.data,
    super.key,
    this.loading,
    this.onRetry,
  });

  final AsyncValue<T> value;
  final Widget Function(T data) data;
  final Widget? loading;
  final VoidCallback? onRetry;

  @override
  Widget build(BuildContext context) {
    final ui = context.ui;
    return value.when(
      data: data,
      loading: () => loading ?? const UiLoadingSkeleton(),
      error: (error, _) {
        final message = error is AppFailure
            ? error.message
            : 'Đã xảy ra lỗi. Vui lòng thử lại.';
        return LayoutBuilder(
          builder: (context, constraints) {
            if (constraints.maxHeight < 260 || constraints.maxWidth < 260) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(10),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.wifi_tethering_error_rounded,
                        size: 26,
                        color: ui.roseAccent,
                      ),
                      const SizedBox(height: 6),
                      Text(
                        message,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(fontSize: 11.5, color: ui.textMuted),
                      ),
                      if (onRetry != null) ...[
                        const SizedBox(height: 8),
                        UiPrimaryButton(
                          label: 'Thử lại',
                          compact: true,
                          tone: UiButtonTone.brand,
                          onPressed: onRetry,
                        ),
                      ],
                    ],
                  ),
                ),
              );
            }
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: UiEmptyStateCard(
                  icon: Icons.wifi_tethering_error_rounded,
                  title: 'Không thể tải dữ liệu',
                  subtitle: message,
                  action: onRetry != null
                      ? UiPrimaryButton(
                          label: 'Thử lại',
                          icon: Icons.refresh_rounded,
                          compact: true,
                          tone: UiButtonTone.brand,
                          onPressed: onRetry,
                        )
                      : null,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
