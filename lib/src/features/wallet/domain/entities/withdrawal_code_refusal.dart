/// Why the server would not take a confirmation code.
///
/// A code rather than a sentence, because each one has a different way out: an
/// expired code has a one-click remedy, a wrong one does not, and a throttled
/// one is a clock. Matching on the message instead would break the day somebody
/// rewords it.
enum WithdrawalCodeRefusal {
  /// The server is asking for a code and none was sent.
  required,

  /// Wrong, unknown, already used, or issued for a different destination — the
  /// server deliberately does not tell them apart, and the remedy is the same.
  invalid,

  /// It was right once. There is a button for this.
  expired,

  /// Another code was asked for too soon, or too many times this hour.
  throttled,
}

/// The server refused a confirmation code.
class WithdrawalCodeException implements Exception {
  const WithdrawalCodeException(this.reason);

  final WithdrawalCodeRefusal reason;

  @override
  String toString() => 'WithdrawalCodeException($reason)';
}

/// The server would not cancel a withdrawal: it has gone out, been decided, or
/// was never the owner's to cancel (a payout filed by an instruction).
class WithdrawalNotCancellableException implements Exception {
  const WithdrawalNotCancellableException();

  @override
  String toString() => 'WithdrawalNotCancellableException()';
}

/// A withdrawal is already waiting for identity verification; one waits at a
/// time.
class WithdrawalAwaitingKycException implements Exception {
  const WithdrawalAwaitingKycException();

  @override
  String toString() => 'WithdrawalAwaitingKycException()';
}

/// This server asks for no confirmation code: the code endpoint answered 404
/// or 503. The summary then carries no code field, the same screen as before
/// the feature existed. Any other failure of the code request is a failure.
class WithdrawalCodeNotOfferedException implements Exception {
  const WithdrawalCodeNotOfferedException();

  @override
  String toString() => 'WithdrawalCodeNotOfferedException()';
}
