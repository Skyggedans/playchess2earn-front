/// Cross-feature contract for session/token access.
///
/// Defined here so neutral infrastructure (authorized HTTP/STOMP clients in
/// `shared/infrastructure/`) can read and refresh tokens without depending on
/// the auth feature directly. The auth feature provides the implementation
/// and the composition root wires it via a Riverpod override.
abstract interface class SessionGateway {
  /// Current cached access token (null when signed out).
  String? get accessToken;

  /// Waits for the access token state to initialize before reading it.
  /// Used by HTTP requests so startup storage restoration is not skipped.
  Future<String?> readAccessToken();

  /// Force a token refresh regardless of local expiry. Returns the new token
  /// or null if refresh failed. Used by HTTP layer on 401.
  Future<String?> refreshAccessToken();

  /// Refresh the access token only if it has expired locally. Returns the
  /// (possibly refreshed) token, or null when not signed in. Used by the
  /// WebSocket layer on connection error.
  Future<String?> refreshIfExpired();

  /// End the session — clear all tokens.
  Future<void> clearSession();
}

/// A refresh that could not reach a verdict -- no network, a timeout, a 5xx
/// while a replica restarts. Not a refusal: the session may well be alive, so
/// nothing that catches this signs the player out (EG-710).
class SessionRefreshUnavailable implements Exception {
  const SessionRefreshUnavailable([this.cause]);

  final Object? cause;
}
