// The shape the games history and the recent-games card render.
//
// A presentation type, not a fixture: `recentGameFromProfile` builds these from
// the real `/game/history/{userId}` payload. It used to live in the demo file
// purely because the demo rows were written first.

/// One row in the games history / recent-games list — one finished ROUND
/// (EG-490). The rounds of a staked series share their game's [id].
typedef RecentGame = ({
  String id,

  /// Which round of a series the row is, or null for a game that only ever
  /// had one — so a single game looks exactly as it did before rounds.
  int? round,
  String mode,
  String timeControl,
  GameKind kind,
  bool isWhite,
  String opponent,

  /// Null when the server did not carry one. It used to arrive as 1500, which
  /// is a real rating somebody could have — the reader has no way to tell it
  /// from a measurement.
  int? opponentRating,
  GameResult result,
  double money,
  int ratingDelta,

  /// When the round ended: the order the history is read in, which [date]
  /// only spells out.
  DateTime playedAt,
  String date,
  String? tournament,
  bool isBookmarked,

  /// What a Tribunal put back after confirming the opponent cheated in this
  /// game, or null — which is every ordinary game.
  ///
  /// One nullable field rather than three, because the three values are
  /// all-or-nothing: a refund has an amount and a case, or there was no refund.
  FairPlayRefundRow? fairPlay,
});

/// The fair-play refund on one game row.
///
/// [ratingRestored] is null when there was nothing to work from — a casual
/// game, or one with no rating history behind it. The money still moved.
/// [paidAt] is null from a server that predates it.
typedef FairPlayRefundRow = ({
  double amount,
  int caseId,
  int? ratingRestored,
  DateTime? paidAt,
});

enum GameKind { casual, rated, tournament }

/// A row's result from the profile user's side. [annulled] is a round a
/// fair-play verdict took the result away from: nobody's win, nobody's loss,
/// and not a draw either.
enum GameResult { win, loss, draw, annulled }
