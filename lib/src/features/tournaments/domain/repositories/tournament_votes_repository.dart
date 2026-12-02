import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';

/// The crowd's "who wins?" on the boards of a running arena.
abstract interface class TournamentVotesRepository {
  /// The tallies of the boards in play; a board nobody voted on may be absent.
  Future<List<BoardVoteTally>> getVotes(String tournamentId);

  /// Casts the viewer's pick on one board and answers with its tally.
  Future<BoardVoteTally> vote({
    required String tournamentId,
    required String gameId,
    required BoardVotePick pick,
  });
}
