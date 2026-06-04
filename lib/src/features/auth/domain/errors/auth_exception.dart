/// Typed domain errors for the authentication feature.
///
/// Data sources map transport-level failures (Dio, platform channels) onto
/// these so the rest of the app can reason about *why* sign-in failed without
/// depending on `dio` or platform specifics.
sealed class AuthException implements Exception {
  const AuthException([this.cause]);

  /// The original error this was mapped from, kept for logging.
  final Object? cause;
}

/// Wrong e-mail/password, or the server rejected the credentials (HTTP 401/403).
///
/// Note: the backend currently returns a generic 401 for both invalid
/// credentials and a disabled (e.g. unconfirmed) account, so the two cannot be
/// told apart here. A dedicated `EmailNotConfirmedException` can be added once
/// the backend exposes a distinguishable signal.
class InvalidCredentialsException extends AuthException {
  const InvalidCredentialsException([super.cause]);
}

/// No connectivity, or the request timed out before reaching the server.
class NetworkException extends AuthException {
  const NetworkException([super.cause]);
}

/// The server is reachable but failed to handle the request (HTTP 5xx).
class ServerException extends AuthException {
  const ServerException([super.cause]);
}

/// The user aborted an interactive sign-in flow (e.g. closed the OAuth window).
class SignInCancelledException extends AuthException {
  const SignInCancelledException([super.cause]);
}

/// Any failure that does not fit the cases above.
class UnknownAuthException extends AuthException {
  const UnknownAuthException([super.cause]);
}
