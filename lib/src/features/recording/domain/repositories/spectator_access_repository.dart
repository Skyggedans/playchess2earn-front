/// The player's choice, made during a game, of whether spectators may see
/// them in it.
abstract interface class SpectatorAccessRepository {
  /// The choice stored for [gameId]; null when none was made for it.
  Future<bool?> read(String gameId);

  Future<void> write(String gameId, {required bool isVisible});
}
