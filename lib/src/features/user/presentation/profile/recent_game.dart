// The shape the games history and the recent-games card render.
//
// A presentation type, not a fixture: `recentGameFromProfile` builds these from
// the real `/game/history/{userId}` payload. It used to live in the demo file
// purely because the demo rows were written first.

/// One row in the games history / recent-games list.
typedef RecentGame = ({
  String id,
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
typedef FairPlayRefundRow = ({double amount, int caseId, int? ratingRestored});

enum GameKind { casual, rated, tournament }

enum GameResult { win, loss, draw }
