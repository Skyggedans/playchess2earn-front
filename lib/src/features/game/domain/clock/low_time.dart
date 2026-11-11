import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';

/// How much of a clock counts as its last seconds: pulsed on the board, and
/// counted aloud for the player whose clock it is.
const lowTimeWindow = Duration(seconds: 10);

/// The second the viewer's own clock is in at [now] — ten down to one — or
/// null when there is nothing to count.
///
/// Only the clock of the player looking: an opponent's last seconds are theirs
/// to hear, and a spectator has no clock. Only while it is actually running —
/// the server charges nobody until both sides have moved — and never once the
/// game is over, when the last frame's clock would otherwise count on.
int? lowTimeSecondOf(GameState state, DateTime now) {
  final side = state.ownSide;

  if (side == null || state.isSpectator) return null;
  if (!(state.status?.isLive ?? false)) return null;
  if (state.lobbyGame?.timeLimit != .limited) return null;
  if (state.currentSide != side || state.history.length < 2) return null;

  final base = side == .white ? state.whitePlayerTime : state.blackPlayerTime;
  final left = base - now.difference(state.timersUpdatedAt ?? state.receivedAt);

  if (left <= Duration.zero || left > lowTimeWindow) return null;

  return (left.inMilliseconds / 1000).ceil();
}

/// Whether a running clock with [left] on it is in the dim half of its pulse.
///
/// The last seconds beat once a second — bright as the second turns, dim for
/// the half after — so the plate draws the eye without a number having to be
/// read. Steady above the window, and steady at zero: a flag that has fallen
/// is not urgent any more.
bool isLowTimeBeat(Duration left) {
  if (left <= Duration.zero || left > lowTimeWindow) return false;

  return left.inMilliseconds % 1000 < 500;
}
