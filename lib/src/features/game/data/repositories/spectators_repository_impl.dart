import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/game/data/datasources/spectators_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/spectators_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/models/spectator.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';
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
  Future<IList<Spectator>> fetchSnapshot() async {
    final spectators = await _remoteDataSource.getSnapshot(_gameId);

    return spectators.map((model) => model.toEntity()).toList().lock;
  }

  @override
  Stream<IList<Spectator>> watch() {
    return _realtimeDataSource.watch().map(
      (spectators) => spectators.map((model) => model.toEntity()).toList().lock,
    );
  }
}
