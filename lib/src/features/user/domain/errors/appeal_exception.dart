/// The server refused to open an appeal because it could not seat a fresh
/// panel right now — too few reviewers who had nothing to do with the original
/// verdict are available.
///
/// A typed error rather than a bare 503, because it is the one refusal that is
/// NOT "you cannot appeal": the window is still open, the statement is still
/// good, and trying again later works. Presenting it as a rejection would tell
/// a player their one appeal was spent when it was not.
class AppealNoReviewersException implements Exception {
  const AppealNoReviewersException([this.cause]);

  /// The transport failure this was raised from, kept for logs.
  final Object? cause;

  @override
  String toString() => 'AppealNoReviewersException($cause)';
}
