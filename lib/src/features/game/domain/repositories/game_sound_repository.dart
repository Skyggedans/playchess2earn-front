import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';

abstract interface class GameSoundRepository {
  Future<GameSoundPreference> read();

  Future<void> write(GameSoundPreference preference);
}
