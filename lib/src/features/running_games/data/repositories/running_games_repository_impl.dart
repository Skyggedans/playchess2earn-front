import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/live_game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/running_games_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';

class RunningGamesRepositoryImpl implements RunningGamesRepository {
  RunningGamesRepositoryImpl({
    required RunningGamesRealtimeDataSource Function(int userId) dataSourceFor,
    required RunningGamesRealtimeDataSource Function() liveDataSource,
    required LiveGameRealtimeDataSource Function(String gameId)
    liveGameDataSourceFor,
  }) : _dataSourceFor = dataSourceFor,
       _liveDataSource = liveDataSource,
       _liveGameDataSourceFor = liveGameDataSourceFor;

  final RunningGamesRealtimeDataSource Function(int userId) _dataSourceFor;
  final RunningGamesRealtimeDataSource Function() _liveDataSource;

  final LiveGameRealtimeDataSource Function(String gameId)
  _liveGameDataSourceFor;

  @override
  Stream<IList<GameState>> watch(int userId) {
    return _dataSourceFor(userId).watch();
  }

  @override
  Stream<IList<GameState>> watchLive() {
    return _liveDataSource().watch();
  }

  @override
  Stream<GameState> watchLiveGame(String gameId) {
    return _liveGameDataSourceFor(gameId).watch();
  }
}
