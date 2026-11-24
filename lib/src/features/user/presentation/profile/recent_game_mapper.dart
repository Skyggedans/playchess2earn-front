import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';

/// Adapts a domain [ProfileGame] to the [RecentGame] row view-model the profile
/// UI renders. The round is named only for a match that had more than one.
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
    stake: game.stake,
    money: game.money,
    ratingDelta: game.ratingDelta,
    playedAt: game.playedAt,
    date: _formatDate(game.playedAt),
    tournament: game.tournamentName,
    isBookmarked: game.isBookmarked,
    fairPlay: _fairPlay(game),
    opponentTitle: game.opponentTitle,
    finalFen: game.finalFen,
    lastMove: game.lastMove,
    moveCount: game.moveCount,
    conclusion: game.conclusionReason,
    match: null,
  );
}

/// The table's rows (EG-814): [rows] in the order given, with the rounds of a
/// match folded into one entry where its first round appears.
///
/// A game id that shows up once is a row of its own — a single game, or the
/// one round of a match a filter left standing, which then still says which
/// round it is. The score of a folded match is counted over every round of it
/// in [all], not just the ones a filter kept: "2–0" over the wins alone would
/// be a different match from the one that was played.
List<GameEntry> groupMatches(List<RecentGame> rows, {List<RecentGame>? all}) {
  final byId = <String, List<RecentGame>>{};

  for (final row in rows) {
    byId.putIfAbsent(row.id, () => []).add(row);
  }

  final everyRound = <String, List<RecentGame>>{};

  for (final row in all ?? rows) {
    everyRound.putIfAbsent(row.id, () => []).add(row);
  }

  return byId.values.map((rounds) {
    if (rounds.length < 2) return (row: rounds.first, rounds: rounds);

    return (
      row: _matchRow(rounds, everyRound[rounds.first.id] ?? rounds),
      rounds: rounds,
    );
  }).toList();
}

/// The one row [rounds] fold into: the latest round's board, mode and kind,
/// the money and rating every shown round moved, and the match's score.
RecentGame _matchRow(List<RecentGame> rounds, List<RecentGame> everyRound) {
  final latest = rounds.reduce((a, b) => _isLater(b, a) ? b : a);

  final (mine, theirs) = everyRound.fold(
    (0.0, 0.0),
    (score, round) => switch (round.result) {
      .win => (score.$1 + 1, score.$2),
      .loss => (score.$1, score.$2 + 1),
      .draw => (score.$1 + .5, score.$2 + .5),
      .annulled => score,
    },
  );

  final result = everyRound.every((round) => round.result == .annulled)
      ? GameResult.annulled
      : mine > theirs
      ? GameResult.win
      : mine < theirs
      ? GameResult.loss
      : GameResult.draw;

  return (
    id: latest.id,
    round: null,
    mode: latest.mode,
    timeControl: latest.timeControl,
    kind: latest.kind,
    isWhite: latest.isWhite,
    opponent: latest.opponent,
    opponentRating: latest.opponentRating,
    result: result,
    stake: latest.stake,
    money: rounds.fold(0, (sum, round) => sum + round.money),
    ratingDelta: rounds.fold(0, (sum, round) => sum + round.ratingDelta),
    playedAt: latest.playedAt,
    date: latest.date,
    tournament: latest.tournament,
    isBookmarked: latest.isBookmarked,
    fairPlay: null,
    opponentTitle: latest.opponentTitle,
    finalFen: latest.finalFen,
    lastMove: latest.lastMove,
    moveCount: latest.moveCount,
    conclusion: latest.conclusion,
    match: (
      rounds: everyRound.length,
      score: '${_points(mine)}–${_points(theirs)}',
    ),
  );
}

bool _isLater(RecentGame a, RecentGame b) {
  final byTime = a.playedAt.compareTo(b.playedAt);

  return byTime != 0 ? byTime > 0 : (a.round ?? 1) > (b.round ?? 1);
}

/// `1½`, `½`, `2` — a series score the way a crosstable writes it.
String _points(double points) {
  final whole = points.floor();
  final hasHalf = points - whole >= .5;

  if (!hasHalf) return '$whole';

  return whole == 0 ? '½' : '$whole½';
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
