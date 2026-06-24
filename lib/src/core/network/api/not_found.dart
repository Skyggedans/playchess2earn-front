import 'package:dio/dio.dart';

/// Whether [error] is a transport failure carrying an HTTP 404 — i.e. the
/// requested resource doesn't exist. Used to bounce a page (e.g. a game opened
/// with an unknown id) to the global not-found screen.
bool isNotFoundError(Object? error) =>
    error is DioException && error.response?.statusCode == 404;
