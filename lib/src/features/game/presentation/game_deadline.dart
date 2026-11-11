import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

/// When a disconnected player loses the game, and which rule gets there first.
///
/// Two independent clocks run against them: the disconnect grace window, and
/// their own move clock, which keeps ticking while they are away. Whichever
/// expires first ends the game — the mockup's "whichever comes first".
class GameDeadline {
  const GameDeadline({
    required this.at,
    required this.startedAt,
    required this.isGraceWindow,
  });

  /// When the game is lost.
  final DateTime at;

  /// When this window started — the ring drains from here to [at].
  final DateTime startedAt;

  /// Whether the grace window is the binding rule (otherwise it is the clock).
  final bool isGraceWindow;

  Duration remaining(DateTime now) {
    final left = at.difference(now);

    return left.isNegative ? Duration.zero : left;
  }

  /// How much of the window is left, 0..1 — what the countdown ring draws.
  double fractionLeft(DateTime now) {
    final total = at.difference(startedAt).inMilliseconds;

    if (total <= 0) return 0;

    return (remaining(now).inMilliseconds / total).clamp(0.0, 1.0);
  }
}

/// `m:ss` (or `h:mm:ss`), clamped at zero — the countdown reading players are
/// used to from the game clocks. Rounded up, so the last second is shown as
/// `0:01` until it has actually elapsed.
String formatCountdown(Duration left) {
  final clamped = left.isNegative
      ? Duration.zero
      : Duration(seconds: (left.inMilliseconds / 1000).ceil());

  final hours = clamped.inHours;
  final minutes = clamped.inMinutes % 60;
  final seconds = (clamped.inSeconds % 60).toString().padLeft(2, '0');

  return hours > 0
      ? '$hours:${minutes.toString().padLeft(2, '0')}:$seconds'
      : '$minutes:$seconds';
}

/// The deadline this player is racing while offline since [offlineSince], or
/// null when nothing is counting down (no grace window configured and an
/// unlimited clock).
GameDeadline? gameDeadline({
  required GameState gameState,
  required DateTime? offlineSince,
}) {
  if (offlineSince == null) return null;

  final grace = gameState.disconnectGrace;
  final graceAt = grace == null ? null : offlineSince.add(grace);
  final flagAt = _flagFallsAt(gameState);

  if (graceAt == null && flagAt == null) return null;

  final isGraceFirst =
      flagAt == null || (graceAt != null && graceAt.isBefore(flagAt));

  return GameDeadline(
    at: isGraceFirst ? graceAt! : flagAt,
    startedAt: offlineSince,
    isGraceWindow: isGraceFirst,
  );
}

/// When this player's own flag falls, measured the way the clocks are: from the
/// timestamp the server's times were taken at. Null on an unlimited game, or
/// when the clock is not running against this player.
DateTime? _flagFallsAt(GameState gameState) {
  final side = gameState.ownSide;

  if (side == null) return null;

  if (gameState.lobbyGame?.timeLimit != GameTimeLimit.limited) return null;

  // Only the side to move is burning time; the other one is not on a deadline.
  if (gameState.currentSide != side) return null;

  final left = side == .white
      ? gameState.whitePlayerTime
      : gameState.blackPlayerTime;

  final since = gameState.timersUpdatedAt ?? gameState.receivedAt;

  return since.add(left);
}

/// Never more than the window the server keeps: a device clock that is behind
/// would otherwise show a longer countdown than the round actually has.
Duration clampedToWindow(Duration? window, Duration left) =>
    window != null && left > window ? window : left;

extension FirstMoveDeadline on GameState {
  /// The first move now due, or null when none is: the frame named a deadline
  /// and fewer than two plies of the round are on the board. The deadline is
  /// kept from the frame that named it, so the ply count is what ends it.
  DateTime? get pendingFirstMoveDueAt =>
      firstMoveDueAt != null && fullMoves < 2 ? firstMoveDueAt : null;
}
