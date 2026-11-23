import 'package:playchess2earn/src/features/game/domain/repositories/game_sound_repository.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';

class SaveGameSoundPreferenceUseCase {
  const SaveGameSoundPreferenceUseCase({required this._repository});

  final GameSoundRepository _repository;

  Future<void> call(GameSoundPreference preference) =>
      _repository.write(preference);
}
