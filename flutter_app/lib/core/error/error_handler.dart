import 'package:dio/dio.dart';
import 'failures.dart';

/// Converts a [DioException] to the appropriate [Failure] subtype.
/// Extracts server-provided error messages from the response body when present.
NetworkFailure dioFailure(DioException e) {
  final data = e.response?.data;
  String? serverMsg;
  if (data is Map<String, dynamic>) {
    serverMsg = (data['error'] ?? data['message'] ?? data['msg']) as String?;
  }
  return NetworkFailure(message: serverMsg ?? e.message ?? 'Network error');
}

/// Wraps a JSON-parsing or type-cast error.
ParseFailure parseFailure([Object? e]) =>
    ParseFailure(message: e?.toString() ?? 'Failed to parse response');
