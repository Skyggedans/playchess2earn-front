import 'package:collection/collection.dart';
import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The game screen's layout choice, remembered on this device.
///
/// A device preference rather than an account setting: which layout suits a
/// phone is a question about that phone, and a guest watching a game has one
/// too. A value an older build (or a hand) wrote falls back to Auto.
class GameLayoutLocalDataSource {
  const GameLayoutLocalDataSource();

  static const _key = 'game_layout';

  Future<CompactGameLayout> read() async {
    final prefs = await SharedPreferences.getInstance();

    return CompactGameLayout.values.firstWhereOrNull(
          (layout) => layout.name == prefs.getString(_key),
        ) ??
        .auto;
  }

  Future<void> write(CompactGameLayout layout) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_key, layout.name);
  }
}
