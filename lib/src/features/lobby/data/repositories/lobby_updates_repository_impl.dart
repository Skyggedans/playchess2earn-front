import 'dart:async';

import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/integration/game_adapter.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_realtime_datasource.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_updates_repository.dart';

class LobbyUpdatesRepositoryImpl implements LobbyUpdatesRepository {
  LobbyUpdatesRepositoryImpl({
    required this._updatesDataSource,
    required this._filteredUpdatesDataSource,
  });

  final LobbyRealtimeDataSource _updatesDataSource;

  final LobbyRealtimeDataSource Function(String topic)
  _filteredUpdatesDataSource;

  @override
  Stream<Game> watchFilteredUpdates(String topic) {
    return _filteredUpdatesDataSource(
      topic,
    ).watchUpdates().map(decodeRealtimeGame);
  }

  @override
  Stream<Game> watchUpdates() {
    return _updatesDataSource.watchUpdates().map(decodeRealtimeGame);
  }
}
