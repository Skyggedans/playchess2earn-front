import 'package:dio/dio.dart';

/// The machine-readable reason the server stamped on a refusal, or null.
///
/// Every coded refusal the backend produces carries it in the same field of the
/// body (`ApiExceptionDto.error`), whatever the status — the status alone is
/// never enough, because one status covers several very different sentences.
/// Reading it lives in `core` because it belongs to the wire format rather than
/// to any one feature.
String? apiErrorCodeOf(Object error) => _bodyOf(error)?['error'] as String?;

/// The sentence the server sent with a refusal, or null.
///
/// Beside the code in the same body (`ApiExceptionDto.message`). It is the
/// server's wording, not the client's — the fallback for a refusal the client
/// has no sentence of its own for, and better than "something went wrong" when
/// the server has already said what was wrong.
String? apiErrorMessageOf(Object error) =>
    _bodyOf(error)?['message'] as String?;

Map<String, dynamic>? _bodyOf(Object error) {
  if (error is! DioException) return null;

  final data = error.response?.data;

  if (data is! Map<String, dynamic>) return null;

  return data;
}
