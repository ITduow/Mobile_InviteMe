/// Generic wrapper that handles both enveloped backend responses:
/// `{ "success": true, "data": { ... }, "message": "..." }`
/// and direct JSON payloads: `{ ... }`.
final class ApiResponse<T> {
  const ApiResponse({
    required this.success,
    required this.data,
    this.message,
  });

  final bool success;
  final T data;
  final String? message;

  static ApiResponse<T> fromJson<T>(
    Object? raw,
    T Function(Object? json) parser,
  ) {
    if (raw is Map<String, dynamic> && raw.containsKey('data')) {
      final successValue = raw['success'];
      return ApiResponse<T>(
        success: successValue is bool ? successValue : true,
        data: parser(raw['data']),
        message: raw['message'] as String?,
      );
    }

    return ApiResponse<T>(
      success: true,
      data: parser(raw),
    );
  }
}
