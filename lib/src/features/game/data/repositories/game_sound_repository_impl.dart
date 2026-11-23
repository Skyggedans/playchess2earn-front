import 'package:playchess2earn/src/features/game/data/datasources/game_sound_local_datasource.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_sound_repository.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound_preference.dart';

class GameSoundRepositoryImpl implements GameSoundRepository {
  const GameSoundRepositoryImpl({required this._localDataSource});

  final GameSoundLocalDataSource _localDataSource;

  @override
  Future<GameSoundPreference> read() => _localDataSource.read();

  @override
  Future<void> write(GameSoundPreference preference) =>
      _localDataSource.write(preference);
}
