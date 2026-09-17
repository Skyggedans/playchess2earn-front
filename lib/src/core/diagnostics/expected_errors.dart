import 'package:dio/dio.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:playchess2earn/src/core/errors/stomp_exception.dart';
import 'package:playchess2earn/src/core/network/api/maintenance_interceptor.dart';

/// Whether [error] is the platform answering, not the platform failing —
/// nothing a report would teach anyone.
///
/// The same line `ProviderScope.retry` in `main()` draws: a 4xx (a 404 for a
/// game that never existed, a 401 on sign-out, a 409 refusal) is a decision,
/// a declared outage is announced, a cancelled request was ours, and a STOMP
/// ERROR frame is the server refusing a move or a message. Everything else —
/// a 5xx, a timeout, a dropped connection, any ordinary throw — is reported.
///
/// Looks through riverpod's `ProviderException`, so a dependent provider gets
/// the same verdict as the root cause it failed on.
bool isExpectedClientError(Object error) {
  final cause = unwrapProviderException(error);

  if (cause is StompException) return true;

  if (cause is! DioException) return false;

  if (cause.type == .cancel) return true;

  if (isDeclaredMaintenanceError(cause)) return true;

  final status = cause.response?.statusCode;

  return status != null && status >= 400 && status < 500;
}

/// The root cause behind riverpod's wrapper, however many providers deep.
///
/// Riverpod 3 hands a dependent that `ref.watch`es a failed provider a
/// `ProviderException` around the original error, and a dependent of that
/// dependent one around the first — the error itself is always at the bottom.
Object unwrapProviderException(Object error) {
  var cause = error;

  while (cause is ProviderException) {
    cause = cause.exception;
  }

  return cause;
}
