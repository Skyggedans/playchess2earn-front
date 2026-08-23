import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/live_game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/running_games_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/data/datasources/watch_pulse_realtime_datasource.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/watch_pulse.dart';
import 'package:playchess2earn/src/features/running_games/domain/repositories/running_games_repository.dart';

class RunningGamesRepositoryImpl implements RunningGamesRepository {
  RunningGamesRepositoryImpl({
    required this._dataSourceFor,
    required this._liveDataSource,
    required this._liveGameDataSourceFor,
    required this._pulseDataSource,
  });

  final RunningGamesRealtimeDataSource Function(int userId) _dataSourceFor;
  final RunningGamesRealtimeDataSource Function() _liveDataSource;

  final LiveGameRealtimeDataSource Function(String gameId)
  _liveGameDataSourceFor;

  final WatchPulseRealtimeDataSource Function() _pulseDataSource;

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

  @override
  Stream<WatchPulse> watchPulse() {
    return _pulseDataSource().watch();
  }
}
