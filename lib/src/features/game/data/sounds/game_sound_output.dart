/// What a board's sound file is played through: a bundled [asset] (relative
/// to `assets/`) at [volume], 0 to 1. A seam so which file and how loud can
/// be tested without an audio device.
abstract interface class GameSoundOutput {
  Future<void> play(String asset, {required double volume});
}
