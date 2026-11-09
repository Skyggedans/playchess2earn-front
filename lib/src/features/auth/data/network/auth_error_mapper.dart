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

        // The server names the reason when two refusals share a status — a 403
        // on sign-in is "confirm your e-mail" or "this account is closed", and
        // those are different screens. Preferred over the status whenever it is
        // present.
        final byCode = _fromErrorCode(error);

        if (byCode != null) return byCode;

        // A validation failure reports the offending fields as `<field>.<rule>`.
        if (status == 400 &&
            _fieldErrors(error).any((e) => e.startsWith('password.'))) {
          return WeakPasswordException(error);
        }

        // Status-only fallback, for refusals the server has not (yet) given a
        // code: on the auth endpoints these all mean the credentials were
        // rejected — 400 Bad Request, 401 Unauthorized, 403 Forbidden (wrong
        // password) and 404 Not Found (unknown e-mail).
        if (status == 400 || status == 401 || status == 403 || status == 404) {
          return InvalidCredentialsException(error);
        }

        if (status == 409) return EmailAlreadyInUseException(error);

        // Budgeted per address and per account (EG-695): the next try is
        // refused whatever is typed, so this is no credentials failure.
        if (status == 429) return TooManyAttemptsException(error);

        if (status == 410) return ExpiredTokenException(error);

        return UnknownAuthException(error);
    }
  }

  /// The code on the OAuth callback URL (`/auth.html?error=<CODE>`), which is
  /// where the server reports a Google sign-in it could not finish.
  ///
  /// Not an HTTP body: the popup is *redirected* there, so the query string is
  /// the only channel back to the opener — there is no status to fall back on,
  /// which is why a code we do not know lands on [UnknownAuthException] rather
  /// than being read as a credentials failure.
  static AuthException fromOAuthCallbackError(String code) {
    return switch (code) {
      'EMAIL_NOT_VERIFIED' => ProviderEmailNotVerifiedException(code),
      'ACCOUNT_DISABLED' => AccountDisabledException(code),
      // Google's own code for "the user pressed Cancel on the consent screen";
      // the server forwards it untouched. A decision, not a failure — shown
      // like a closed popup, i.e. not at all.
      'access_denied' => SignInCancelledException(code),
      _ => UnknownAuthException(code),
    };
  }

  static AuthException? _fromErrorCode(DioException error) {
    return switch (_body(error)?['error']) {
      'EMAIL_TAKEN' => EmailAlreadyInUseException(error),
      'NICKNAME_TAKEN' => NicknameAlreadyInUseException(error),
      'EMAIL_NOT_CONFIRMED' => EmailNotConfirmedException(error),
      'ACCOUNT_DISABLED' => AccountDisabledException(error),
      'WEAK_PASSWORD' => WeakPasswordException(error),
      'TOKEN_EXPIRED' => ExpiredTokenException(error),
      'TOKEN_INVALID' => InvalidTokenException(error),
      _ => null,
    };
  }

  static List<String> _fieldErrors(DioException error) {
    final raw = _body(error)?['fieldErrors'];

    if (raw is! List) return const [];

    return raw.whereType<String>().toList();
  }

  /// The error body, or null when the response is not the JSON shape we expect.
  ///
  /// A 4xx from outside the application (a proxy, an nginx error page) carries a
  /// string or HTML here, so this must never assume a map.
  static Map<String, dynamic>? _body(DioException error) {
    final data = error.response?.data;

    return data is Map<String, dynamic> ? data : null;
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
