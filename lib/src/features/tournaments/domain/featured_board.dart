import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';

/// Why a board was put in front of the people watching.
enum FeaturedReason {
  /// The player in first place is on it.
  leader,

  /// Somebody holding a place that counts is on it.
  prizePlace,

  /// Nobody near the top is playing; this is simply the best-placed board.
  topBoard,
}

/// The one board a spectator is shown, and why.
class FeaturedBoard {
  const FeaturedBoard({required this.board, required this.reason});

  final TournamentBoard board;
  final FeaturedReason reason;
}

/// Picks the board worth watching out of [boards]: the one with the
/// best-placed player on it, the lower board number breaking a tie.
///
/// Deliberately not the board with the least time or the most watchers — both
/// change by the second, and a stage that swaps its board every few seconds
/// shows nobody a game. A standing moves when a game ends, so this choice holds
/// for about as long as the game it chose.
///
/// [places] is how many places count: the paid ones, or a free arena's podium.
FeaturedBoard? featuredBoardOf(
  List<TournamentBoard> boards, {
  required int places,
}) {
  final live = boards.where((it) => !it.isFinished).toList()
    ..sort((a, b) {
      final byRank = _bestRank(a).compareTo(_bestRank(b));

      return byRank != 0 ? byRank : a.boardNumber.compareTo(b.boardNumber);
    });

  final board = live.firstOrNull;

  if (board == null) return null;

  final best = _bestRank(board);

  return FeaturedBoard(
    board: board,
    reason: switch (best) {
      1 => .leader,
      _ when best <= places => .prizePlace,
      _ => .topBoard,
    },
  );
}

/// A player the standings have not placed yet sorts behind everyone they have.
const int _unranked = 1 << 30;

int _bestRank(TournamentBoard board) {
  final white = board.white.rank ?? _unranked;
  final black = board.black.rank ?? _unranked;

  return white < black ? white : black;
}
