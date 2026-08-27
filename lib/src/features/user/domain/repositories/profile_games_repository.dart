import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';

abstract class ProfileGamesRepository {
  /// A profile user's finished games, newest first.
  Future<List<ProfileGame>> getUserGames(int userId);

  /// The caller's own games among [gameIds], as one PGN document.
  ///
  /// Ids that are unknown or belong to somebody else are skipped by the server
  /// rather than refused, so this can come back with fewer games than were
  /// asked for — or, when none of them survive, empty.
  Future<String> exportPgn(List<String> gameIds);
}
