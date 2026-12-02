import 'package:playchess2earn/src/features/tournaments/data/api/tournaments_api.dart';
import 'package:playchess2earn/src/features/tournaments/data/mappers/tournaments_mapper.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/board_vote.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_votes_repository.dart';

class TournamentVotesRepositoryImpl implements TournamentVotesRepository {
  const TournamentVotesRepositoryImpl({required this._api});

  final TournamentsApi _api;

  @override
  Future<List<BoardVoteTally>> getVotes(String tournamentId) async =>
      boardVoteTalliesToEntities(await _api.getVotes(tournamentId));

  @override
  Future<BoardVoteTally> vote({
    required String tournamentId,
    required String gameId,
    required BoardVotePick pick,
  }) async => boardVoteTallyModelToEntity(
    await _api.vote(tournamentId, gameId, {'pick': pick.wire}),
  );
}
