import 'package:playchess2earn/src/features/tournaments/data/api/tournaments_api.dart';
import 'package:playchess2earn/src/features/tournaments/domain/arena_reaction.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_reactions_repository.dart';

class TournamentReactionsRepositoryImpl
    implements TournamentReactionsRepository {
  const TournamentReactionsRepositoryImpl({required this._api});

  final TournamentsApi _api;

  @override
  Future<void> send({
    required String tournamentId,
    required ArenaReaction reaction,
  }) => _api.react(tournamentId, {'kind': reaction.wire});
}
