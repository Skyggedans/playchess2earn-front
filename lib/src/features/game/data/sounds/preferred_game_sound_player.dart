import 'package:playchess2earn/src/features/game/data/sounds/game_sound_output.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';

/// The bundled file (relative to `assets/`) [sound] is in [soundSet], or null
/// for a set that makes no sound.
String? gameSoundAsset(GameSoundSet soundSet, GameSound sound) =>
    switch (soundSet) {
      .off => null,
      _ => 'sounds/${soundSet.name}/${sound.name}.wav',
    };

/// Plays a board's sounds the way this device asked for them (EG-801): the
/// chosen set's file at the chosen volume, and nothing for Off or a volume of
/// zero.
///
/// [preference] is read at every sound rather than once, so a set or volume
/// changed in the settings is heard on the very next move.
class PreferredGameSoundPlayer implements GameSoundPlayer {
  PreferredGameSoundPlayer({required this._output, required this._preference});

  final GameSoundOutput _output;
  final GameSoundPreference Function() _preference;

  @override
  Future<void> play(GameSound sound) async {
    final preference = _preference();
    final asset = gameSoundAsset(preference.soundSet, sound);

    if (asset == null || preference.volume <= 0) return;

    await _output.play(asset, volume: preference.volume);
  }
}
