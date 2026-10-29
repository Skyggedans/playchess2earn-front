import 'package:shared_preferences/shared_preferences.dart';

/// Whether spectators may see the player in a game, as chosen during that
/// game, remembered on this device so it survives a reload mid-game.
///
/// Only the last game's choice is kept: a player holds one Full seat at a time
/// (GR-PRES-18), and a choice made once for one game must not quietly expose
/// them in every later one — a new game starts from the settings default
/// instead. A value for another game, or one no build wrote, reads as none.
class SpectatorAccessLocalDataSource {
  const SpectatorAccessLocalDataSource();

  static const _key = 'recording.spectatorAccess';

  Future<bool?> read(String gameId) async {
    final prefs = await SharedPreferences.getInstance();

    return {
      _entry(gameId, isVisible: true): true,
      _entry(gameId, isVisible: false): false,
    }[prefs.getString(_key)];
  }

  Future<void> write(String gameId, {required bool isVisible}) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_key, _entry(gameId, isVisible: isVisible));
  }

  static String _entry(String gameId, {required bool isVisible}) =>
      '$gameId:${isVisible ? 1 : 0}';
}
