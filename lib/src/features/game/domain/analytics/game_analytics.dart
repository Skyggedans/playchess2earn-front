import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// The product event for the board going from [previous] to [next] (EG-871),
/// or null when the change is not one GA4 is told about.
///
/// Only a player's own board counts: a spectator neither starts nor finishes
/// anything. A start is a live board with no move on it yet, reached from
/// nothing (the page has just opened on a fresh board) or from a board that
/// was not live (the opponent arrived, or the next round of a rematch began),
/// so a page reloaded in the middle of a game is not a second start. A finish
/// is the frame that ends a game the page saw unfinished, so a finished game
/// opened from the history is not one.
AnalyticsEvent? gameAnalyticsEventFor({
  required GameState? previous,
  required GameState next,
}) {
  if (next.isSpectator || next.ownSide == null) return null;

  final status = next.status;

  if (status == null) return null;

  final wasLive = previous?.status?.isLive ?? false;
  final wasFinished = previous?.status?.isFinished ?? false;

  if (status.isLive && !wasLive && next.history.isEmpty) {
    return AnalyticsEvent.gameStart(
      gameType: _gameType(next),
      variant: _variant(next),
      timeControl: _timeControl(next),
      isStaked: _isStaked(next),
    );
  }

  if (previous == null || wasFinished || !status.isFinished) return null;

  return AnalyticsEvent.gameFinish(
    result: _result(next, status),
    gameType: _gameType(next),
    variant: _variant(next),
    timeControl: _timeControl(next),
    isStaked: _isStaked(next),
  );
}

String _result(GameState state, GameStatus status) {
  if (status == .aborted) return 'aborted';

  final winner = state.winnerSide;

  if (status == .drawn || winner == null) return 'drawn';

  return winner == state.ownSide ? 'won' : 'lost';
}

String _gameType(GameState state) => state.lobbyGame?.type.name ?? 'unknown';

String _variant(GameState state) => state.lobbyGame?.variant.name ?? 'unknown';

bool _isStaked(GameState state) {
  final bet = state.lobbyGame?.bet;

  return bet != null && !bet.isZero;
}

/// `3+2` for three minutes and two seconds a move, `30s+0` for a clock under
/// a minute, `unlimited` for a game without one.
String _timeControl(GameState state) {
  final game = state.lobbyGame;

  if (game == null) return 'unknown';

  if (game.timeLimit != .limited) return 'unlimited';

  final base = game.time.inSeconds < 60
      ? '${game.time.inSeconds}s'
      : '${game.time.inMinutes}';

  return '$base+${game.timeIncrement.inSeconds}';
}
