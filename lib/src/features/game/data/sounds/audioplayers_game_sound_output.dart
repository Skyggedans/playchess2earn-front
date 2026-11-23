import 'package:audioplayers/audioplayers.dart';
import 'package:playchess2earn/src/features/game/data/sounds/game_sound_output.dart';

/// The board's sounds through `audioplayers`: one low-latency player a file,
/// made on first use and kept, so a move is heard as it lands rather than
/// after a file has been opened.
class AudioplayersGameSoundOutput implements GameSoundOutput {
  final _players = <String, AudioPlayer>{};

  @override
  Future<void> play(String asset, {required double volume}) async {
    try {
      // `AudioCache`'s default prefix is `assets/`, which is where the bundle
      // keeps them.
      final player = _players.putIfAbsent(
        asset,
        () => AudioPlayer(playerId: 'pc2e-${asset.replaceAll('/', '-')}'),
      );

      await player.stop();
      await player.play(AssetSource(asset), volume: volume, mode: .lowLatency);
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
