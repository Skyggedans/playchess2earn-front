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

/// Wrong e-mail or password.
///
/// Narrower than it used to be: the backend answered a generic 401 for a
/// rejected password AND for an account that could not sign in for other
/// reasons, so everything collapsed here. Those now arrive as
/// [EmailNotConfirmedException] and [AccountDisabledException].
class InvalidCredentialsException extends AuthException {
  const InvalidCredentialsException([super.cause]);
}

/// The password was right, but the address behind it was never verified.
///
/// Distinct from [InvalidCredentialsException] because the way out is
/// different: there is nothing to retype, only a link to re-send.
class EmailNotConfirmedException extends AuthException {
  const EmailNotConfirmedException([super.cause]);
}

/// The account was closed. Nothing the sign-in form can do about it.
class AccountDisabledException extends AuthException {
  const AccountDisabledException([super.cause]);
}

/// Sign-up: the e-mail already belongs to an account.
class EmailAlreadyInUseException extends AuthException {
  const EmailAlreadyInUseException([super.cause]);
}

/// Sign-up: the username already belongs to an account.
class NicknameAlreadyInUseException extends AuthException {
  const NicknameAlreadyInUseException([super.cause]);
}

/// The server rejected the password as too weak.
///
/// The client checks the same three criteria before submitting, so reaching
/// this means the two policies have drifted — which is exactly when a precise
/// error matters most.
class WeakPasswordException extends AuthException {
  const WeakPasswordException([super.cause]);
}

/// A confirmation or reset link that is unknown, already spent, or of the wrong
/// kind. Unrecoverable: the user needs a new one.
class InvalidTokenException extends AuthException {
  const InvalidTokenException([super.cause]);
}

/// A confirmation or reset link that was valid but has run out of time.
///
/// Kept apart from [InvalidTokenException] because it has a one-click way out
/// ("send me a fresh link") that a bogus link does not.
class ExpiredTokenException extends AuthException {
  const ExpiredTokenException([super.cause]);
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
