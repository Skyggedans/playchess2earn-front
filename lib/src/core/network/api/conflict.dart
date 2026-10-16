import 'package:dio/dio.dart';

/// Whether [error] is a transport failure carrying an HTTP 409 — the server
/// refusing a write because the same write already landed or the row moved.
bool isConflictError(Object? error) =>
    error is DioException && error.response?.statusCode == 409;
