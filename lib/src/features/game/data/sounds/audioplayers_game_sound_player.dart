import 'package:audioplayers/audioplayers.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';

/// The board's sounds through `audioplayers`: one low-latency player a sound,
/// made on first use and kept, so a move is heard as it lands rather than
/// after a file has been opened.
class AudioplayersGameSoundPlayer implements GameSoundPlayer {
  final _players = <GameSound, AudioPlayer>{};

  static String _asset(GameSound sound) => switch (sound) {
    .move => 'sounds/classic/move.wav',
    .capture => 'sounds/classic/capture.wav',
    .check => 'sounds/classic/check.wav',
    .end => 'sounds/classic/end.wav',
    .tick => 'sounds/classic/tick.wav',
  };

  @override
  Future<void> play(GameSound sound) async {
    try {
      final player = _players.putIfAbsent(sound, () {
        final created = AudioPlayer(playerId: 'pc2e-${sound.name}');

        // `AudioCache`'s default prefix is `assets/`, which is where the
        // bundle keeps them.
        return created;
      });

      await player.stop();
      await player.play(AssetSource(_asset(sound)), mode: .lowLatency);
    } on Object {
      // A browser that has not been interacted with refuses to play, and a
      // device may have no output at all. A sound that cannot be made is not
      // an error the player needs telling about.
    }
  }

  Future<void> dispose() async {
    for (final player in _players.values) {
      await player.dispose();
    }

    _players.clear();
  }
}
