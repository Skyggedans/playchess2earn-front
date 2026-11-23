// The board's sound preference and player, exposed for cross-feature
// composition. Consumer: settings (Settings → Game, where a device picks a
// sound set and a volume and hears a preview).
export 'package:playchess2earn/src/features/game/application/game_sound_controller.dart'
    show GameSoundController, gameSoundControllerProvider;
export 'package:playchess2earn/src/features/game/application/providers.dart'
    show gameSoundPlayerProvider;
export 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart'
    show GameSound, GameSoundPlayer;
export 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';
