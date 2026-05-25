import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/running_games_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';

class RunningGamesRepositoryImpl implements RunningGamesRepository {
  RunningGamesRepositoryImpl({
    required RunningGamesRealtimeDataSource Function(int userId) dataSourceFor,
  }) : _dataSourceFor = dataSourceFor;

  final RunningGamesRealtimeDataSource Function(int userId) _dataSourceFor;

  @override
  Stream<IList<GameState>> watch(int userId) {
    return _dataSourceFor(userId).watch().map(
      (games) => games.map(stompGameStateModelToGameState).toIList(),
    );
  }
}
