import 'package:dio/dio.dart';
import 'package:flutter/services.dart';
import 'package:playchess2earn/src/features/auth/domain/errors/auth_exception.dart';

/// Maps transport-level failures onto typed [AuthException]s.
abstract final class AuthErrorMapper {
  static AuthException map(Object error) {
    if (error is AuthException) return error;
    if (error is DioException) return _fromDio(error);
    if (error is PlatformException) return _fromPlatform(error);

    return UnknownAuthException(error);
  }

  static AuthException _fromDio(DioException error) {
    switch (error.type) {
      case DioExceptionType.connectionError:
      case DioExceptionType.connectionTimeout:
      case DioExceptionType.sendTimeout:
      case DioExceptionType.receiveTimeout:
      case DioExceptionType.badCertificate:
        return NetworkException(error);
      case DioExceptionType.cancel:
        return SignInCancelledException(error);
      case DioExceptionType.badResponse:
      case DioExceptionType.unknown:
        final status = error.response?.statusCode;

        // No status means no response reached us (offline, CORS-blocked,
        // server unreachable) — treat as a connectivity problem.
        if (status == null) return NetworkException(error);

        if (status >= 500) return ServerException(error);

        // On the auth endpoints these all mean the credentials were rejected:
        // 400 Bad Request, 401 Unauthorized, 403 Forbidden (wrong password) and
        // 404 Not Found (the backend returns "User not found" for an unknown
        // e-mail).
        if (status == 400 || status == 401 || status == 403 || status == 404) {
          return InvalidCredentialsException(error);
        }

        return UnknownAuthException(error);
    }
  }

  static AuthException _fromPlatform(PlatformException error) {
    // flutter_web_auth_2 throws code 'CANCELED' when the user closes the
    // OAuth window.
    if (error.code == 'CANCELED') {
      return SignInCancelledException(error);
    }

    return UnknownAuthException(error);
  }
}
