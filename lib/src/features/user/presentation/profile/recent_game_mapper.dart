import 'package:intl/intl.dart';
import 'package:playchess2earn/src/features/game/integration/enums.dart';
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
    timeControl: '${game.timeBase}+${game.timeIncrement}',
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
/// and matching the keys used by `gameModeIcon` and [gameModeFilters].
String _modeKey(ProfileGame game) {
  return game.variant == GameVariant.classic
      ? speedModeKey(
          GameSpeedClass.fromTimeControl(game.timeBase, game.timeIncrement),
        )
      : variantModeKey(game.variant);
}

/// The result from the profile user's perspective, derived from the winning
/// side and the side they played.
GameResult _result(ProfileGame game) {
  if (game.winnerSide == null) return .draw;

  return game.winnerSide == game.side ? .win : .loss;
}

String _formatDate(DateTime d) => DateFormat('MMM d, HH:mm').format(d);
