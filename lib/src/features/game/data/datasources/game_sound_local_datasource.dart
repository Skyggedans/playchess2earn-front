import 'package:collection/collection.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// The board's sound set and volume, remembered on this device (EG-801).
///
/// A device preference, as the game screen layout is: how loud a board should
/// be is a question about the speaker in front of the player, and a guest
/// watching a game hears one too. A set an older build (or a hand) wrote falls
/// back to the default, minimal set (the owner's pick, EG-801), and a volume
/// outside 0–1 to full.
class GameSoundLocalDataSource {
  const GameSoundLocalDataSource();

  static const _setKey = 'game_sound_set';
  static const _volumeKey = 'game_sound_volume';

  Future<GameSoundPreference> read() async {
    final prefs = await SharedPreferences.getInstance();
    const fallback = GameSoundPreference();

    final soundSet = GameSoundSet.values.firstWhereOrNull(
      (candidate) => candidate.name == prefs.getString(_setKey),
    );

    final volume = prefs.getDouble(_volumeKey);
    final isVolumeValid = volume != null && volume >= 0 && volume <= 1;

    return GameSoundPreference(
      soundSet: soundSet ?? fallback.soundSet,
      volume: isVolumeValid ? volume : fallback.volume,
    );
  }

  Future<void> write(GameSoundPreference preference) async {
    final prefs = await SharedPreferences.getInstance();

    await prefs.setString(_setKey, preference.soundSet.name);
    await prefs.setDouble(_volumeKey, preference.volume.clamp(0, 1));
  }
}
