import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_votes_repository.dart';

/// Casts the signed-in viewer's "who wins?" pick on one board.
class CastBoardVoteUseCase {
  const CastBoardVoteUseCase({required this._repository});

  final TournamentVotesRepository _repository;

  Future<BoardVoteTally> call({
    required String tournamentId,
    required String gameId,
    required BoardVotePick pick,
  }) =>
      _repository.vote(tournamentId: tournamentId, gameId: gameId, pick: pick);
}
