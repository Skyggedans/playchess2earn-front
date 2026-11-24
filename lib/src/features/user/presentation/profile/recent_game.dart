import 'package:playchess2earn/src/features/user/domain/enums/profile_game_conclusion_reason.dart';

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

  /// What the round was played for; zero for a free game.
  double stake,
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

  /// The opponent's playing title (GM, IM, FM…), or null.
  String? opponentTitle,

  /// How the board ended (EG-814): its last position, the move into it as
  /// UCI, the full moves played and the rule that ended it. A row with no
  /// [finalFen] has no board to preview.
  String? finalFen,
  String? lastMove,
  int moveCount,
  ProfileGameConclusionReason? conclusion,

  /// Set only on the one row a match is folded into (EG-814): how many rounds
  /// it had and the score they add up to. Null on every game and every round.
  MatchSummary? match,
});

/// A match folded into one row: how many rounds are under it and the score,
/// from the profile owner's side first (`1½–½`).
typedef MatchSummary = ({int rounds, String score});

/// One row of the table: a game, or a match of several rounds under one id.
///
/// [rounds] is the game alone for a single game; for a match it is its rounds
/// in the order the table reads them, and [row] is the one they fold into.
typedef GameEntry = ({RecentGame row, List<RecentGame> rounds});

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
