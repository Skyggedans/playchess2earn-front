import 'package:playchess2earn/src/features/tournaments/domain/arena_reaction.dart';

/// The way a reaction gets to the server. It comes back, with everyone else's,
/// on the arena's reactions topic.
abstract interface class TournamentReactionsRepository {
  Future<void> send({
    required String tournamentId,
    required ArenaReaction reaction,
  });
}
