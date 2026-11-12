import 'package:playchess2earn/src/features/tournaments/domain/arena_reaction.dart';
import 'package:playchess2earn/src/features/tournaments/domain/repositories/tournament_reactions_repository.dart';

/// Sends the signed-in viewer's reaction to a running arena.
class SendArenaReactionUseCase {
  const SendArenaReactionUseCase({required this._repository});

  final TournamentReactionsRepository _repository;

  Future<void> call({
    required String tournamentId,
    required ArenaReaction reaction,
  }) => _repository.send(tournamentId: tournamentId, reaction: reaction);
}
