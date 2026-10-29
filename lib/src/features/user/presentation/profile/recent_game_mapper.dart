import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';

/// Adapts a domain [ProfileGame] to the [RecentGame] row view-model the profile
/// UI renders. Fields the backend doesn't track yet (bookmark, and the
/// tournament's NAME) default to empty. The round is named only for a match
/// that had more than one.
RecentGame recentGameFromProfile(ProfileGame game) {
  return (
    id: game.id,
    round: game.roundCount > 1 ? game.roundNumber : null,
    mode: _modeKey(game),
    timeControl: timeControlLabel(game.timeBase, game.timeIncrement),
    // The server's own answer, in the server's own order. It used to be
    // `stake > 0`, which is half the rule: a tournament game carries no stake
    // because the tournament holds the money, so every arena game came through
    // as casual — and GamePlayers hides the rating delta of a casual game, so
    // the one it had genuinely earned was hidden behind the wrong label.
    kind: switch (game) {
      _ when game.isTournament => GameKind.tournament,
      _ when game.isRated => GameKind.rated,
      _ => GameKind.casual,
    },
    isWhite: game.side == GameSide.white,
    opponent: game.opponentNickname ?? 'Unknown',
    opponentRating: game.opponentRating,
    result: _result(game),
    money: game.money,
    ratingDelta: game.ratingDelta,
    playedAt: game.playedAt,
    date: _formatDate(game.playedAt),
    // Deliberately still null. This slot draws a tournament's NAME under a
    // trophy, and only the fact is on the wire — the row already says
    // TOURNAMENT on its chip, and writing the word "Tournament" where a name
    // goes would read as one.
    tournament: null,
    isBookmarked: false,
    fairPlay: _fairPlay(game),
  );
}

/// The refund a Tribunal paid on this game, or null.
///
/// Both halves must be present: an amount with no case cannot be explained to
/// the player, and a case with no amount is not a refund.
FairPlayRefundRow? _fairPlay(ProfileGame game) {
  final amount = game.fairPlayRefund;
  final caseId = game.fairPlayCaseId;

  if (amount == null || caseId == null) return null;

  return (
    amount: amount,
    caseId: caseId,
    ratingRestored: game.fairPlayRatingRestored,
    paidAt: game.fairPlayRefundPaidAt,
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
/// whole minutes and the increment to whole seconds (e.g. `5+8`). Shared with
/// the lockout's row for the case's game, which reads the same wire units.
String timeControlLabel(int timeBase, int timeIncrement) =>
    '${timeBase ~/ 60000}+${timeIncrement ~/ 1000}';

/// The result from the profile user's perspective, derived from the winning
/// side and the side they played — unless a fair-play verdict annulled the
/// round, which leaves the board's winner on record and the result to nobody.
GameResult _result(ProfileGame game) {
  if (game.isAnnulled) return .annulled;

  if (game.winnerSide == null) return .draw;

  return game.winnerSide == game.side ? .win : .loss;
}

String _formatDate(DateTime d) => appDate('MMM d, HH:mm').format(d);
