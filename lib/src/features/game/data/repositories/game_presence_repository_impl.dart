import 'package:playchess2earn/src/features/game/data/datasources/game_presence_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_presence_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_presence_repository.dart';

class GamePresenceRepositoryImpl implements GamePresenceRepository {
  GamePresenceRepositoryImpl({required this._realtimeDataSource});

  final GamePresenceRealtimeDataSource _realtimeDataSource;

  @override
  Stream<GamePresence> watch() {
    return _realtimeDataSource.watch().map(gamePresenceModelToEntity);
  }
}
