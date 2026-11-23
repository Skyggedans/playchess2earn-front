import 'package:freezed_annotation/freezed_annotation.dart';

part 'game_sound_preference.freezed.dart';

/// The families of board sounds a player can pick from (EG-801), each a
/// move, a capture, a check, an end and a tick.
enum GameSoundSet {
  /// The board's first sounds.
  classic,

  /// A wooden piece knocked down on a wooden board.
  wood,

  /// Soft, muted taps.
  minimal,

  /// No sound at all.
  off,
}

/// How this device's board sounds: which [soundSet], and how loud, from 0
/// (silent) to 1 (the files as recorded).
@Freezed(fromJson: false, toJson: false)
abstract class GameSoundPreference with _$GameSoundPreference {
  const factory GameSoundPreference({
    @Default(GameSoundSet.classic) GameSoundSet soundSet,
    @Default(1.0) double volume,
  }) = _GameSoundPreference;
}
