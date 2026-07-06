import 'package:intl/intl.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';

/// Adapts a domain [ProfileGame] to the [RecentGame] row view-model the profile
/// UI renders. Fields the backend doesn't track yet (rating delta, tournament,
/// bookmark) default to empty.
RecentGame recentGameFromProfile(ProfileGame game) {
  return (
    id: game.id,
    mode: _modeKey(game),
    timeControl: _timeControl(game),
    kind: game.stake > 0 ? GameKind.rated : GameKind.casual,
    isWhite: game.side == GameSide.white,
    opponent: game.opponentNickname ?? 'Unknown',
    opponentRating: game.opponentRating ?? 1500,
    result: _result(game),
    money: game.money,
    ratingDelta: game.ratingDelta,
    date: _formatDate(game.playedAt),
    tournament: null,
    isBookmarked: false,
  );
}

/// The display "mode" key: the speed bucket for standard chess, otherwise the
/// variant — both sourced from the game feature's enums (see [game_mode.dart]),
/// and matching the keys used by `gameModeIcon` and [gameModeFilters]. The
/// speed bucket comes straight from the server (authoritative), not re-derived.
String _modeKey(ProfileGame game) {
  return game.variant == GameVariant.classic
      ? speedModeKey(game.speed)
      : variantModeKey(game.variant);
}

/// The "base+increment" label. Wire values are milliseconds, so reduce base to
/// whole minutes and the increment to whole seconds (e.g. `5+8`).
String _timeControl(ProfileGame game) =>
    '${game.timeBase ~/ 60000}+${game.timeIncrement ~/ 1000}';

/// The result from the profile user's perspective, derived from the winning
/// side and the side they played.
GameResult _result(ProfileGame game) {
  if (game.winnerSide == null) return .draw;

  return game.winnerSide == game.side ? .win : .loss;
}

String _formatDate(DateTime d) => DateFormat('MMM d, HH:mm').format(d);
