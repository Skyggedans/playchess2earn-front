import 'package:dio/dio.dart';

/// The machine-readable reason the server stamped on a refusal, or null.
///
/// Every coded refusal the backend produces carries it in the same field of the
/// body (`ApiExceptionDto.error`), whatever the status — the status alone is
/// never enough, because one status covers several very different sentences.
/// Reading it lives in `core` because it belongs to the wire format rather than
/// to any one feature.
String? apiErrorCodeOf(Object error) {
  if (error is! DioException) return null;

  final data = error.response?.data;

  if (data is! Map<String, dynamic>) return null;

  return data['error'] as String?;
}
