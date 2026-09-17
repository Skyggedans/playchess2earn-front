import 'package:playchess2earn/src/features/game/data/datasources/game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';

class GameRepositoryImpl implements GameRepository {
  GameRepositoryImpl({
    required this._remoteDataSource,
    required this._realtimeDataSource,
  });

  final GameRemoteDataSource _remoteDataSource;
  final GameRealtimeDataSource _realtimeDataSource;

  @override
  Future<Game> getById(String id) async {
    return gameModelToGame(await _remoteDataSource.getById(id));
  }

  @override
  Stream<GameState> watchState() {
    return _realtimeDataSource.watchState().map(stompGameStateModelToGameState);
  }

  @override
  void requestSnapshot() => _realtimeDataSource.requestSnapshot();
}
