import 'package:playchess2earn/src/features/game/data/datasources/spectators_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/spectators_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/mappers/spectator_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/spectators_repository.dart';

class SpectatorsRepositoryImpl implements SpectatorsRepository {
  SpectatorsRepositoryImpl({
    required this._realtimeDataSource,
    required this._remoteDataSource,
    required this._gameId,
  });

  final String _gameId;
  final SpectatorsRealtimeDataSource _realtimeDataSource;
  final SpectatorsRemoteDataSource _remoteDataSource;

  @override
  Future<GameAudience> fetchSnapshot() async =>
      gameAudienceModelToEntity(await _remoteDataSource.getSnapshot(_gameId));

  @override
  Stream<GameAudience> watch() =>
      _realtimeDataSource.watch().map(gameAudienceModelToEntity);
}
