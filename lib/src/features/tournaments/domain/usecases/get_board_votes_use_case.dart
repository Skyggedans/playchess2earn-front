import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_votes_repository.dart';

/// The crowd's "who wins?" tallies on the boards of a running arena.
class GetBoardVotesUseCase {
  const GetBoardVotesUseCase({required this._repository});

  final TournamentVotesRepository _repository;

  Future<List<BoardVoteTally>> call(String tournamentId) =>
      _repository.getVotes(tournamentId);
}
