/// The server would not start a game against the computer (EG-883).
sealed class BotGameException implements Exception {
  const BotGameException();
}

/// The player already has a game against the computer running — one at a
/// time. [gameId] names it when the server said which.
class BotGameActiveException extends BotGameException {
  const BotGameActiveException({this.gameId});

  final String? gameId;

  @override
  String toString() => 'BotGameActiveException($gameId)';
}

/// The computer does not play the variant asked for.
class BotVariantUnsupportedException extends BotGameException {
  const BotVariantUnsupportedException();

  @override
  String toString() => 'BotVariantUnsupportedException()';
}
