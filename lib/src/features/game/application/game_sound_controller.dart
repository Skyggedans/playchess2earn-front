import 'package:playchess2earn/src/features/game/data/datasources/game_sound_local_datasource.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_sound_repository_impl.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_sound_repository.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/get_game_sound_preference_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/save_game_sound_preference_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'game_sound_controller.g.dart';

@riverpod
GameSoundRepository gameSoundRepository(Ref ref) =>
    const GameSoundRepositoryImpl(localDataSource: GameSoundLocalDataSource());

@riverpod
GetGameSoundPreferenceUseCase getGameSoundPreferenceUseCase(Ref ref) =>
    GetGameSoundPreferenceUseCase(
      repository: ref.watch(gameSoundRepositoryProvider),
    );

@riverpod
SaveGameSoundPreferenceUseCase saveGameSoundPreferenceUseCase(Ref ref) =>
    SaveGameSoundPreferenceUseCase(
      repository: ref.watch(gameSoundRepositoryProvider),
    );

/// This device's board sounds: the set and the volume (EG-801).
///
/// Synchronous state with an asynchronous load behind it, as the game screen
/// layout: the player needs a preference for the very first move, and the
/// stored one arrives a tick later. A change applies at once and is written
/// behind it — and a change made before the stored one arrives is not undone
/// by it.
@Riverpod(keepAlive: true)
class GameSoundController extends _$GameSoundController {
  var _wasChanged = false;

  @override
  GameSoundPreference build() {
    ref.read(getGameSoundPreferenceUseCaseProvider).call().then((stored) {
      if (!_wasChanged) state = stored;
    }).ignore();

    return const GameSoundPreference();
  }

  void selectSet(GameSoundSet soundSet) =>
      _save(state.copyWith(soundSet: soundSet));

  void setVolume(double volume) =>
      _save(state.copyWith(volume: volume.clamp(0, 1)));

  void _save(GameSoundPreference preference) {
    _wasChanged = true;
    state = preference;

    ref.read(saveGameSoundPreferenceUseCaseProvider).call(preference).ignore();
  }
}
