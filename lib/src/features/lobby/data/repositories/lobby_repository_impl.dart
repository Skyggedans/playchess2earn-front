import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_realtime_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_status.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';

class LobbyRepositoryImpl implements LobbyRepository {
  LobbyRepositoryImpl({
    required LobbyRemoteDataSource remoteDataSource,
    required LobbyRealtimeDataSource updatesDataSource,
    required LobbyRealtimeDataSource Function(String topic)
    filteredUpdatesDataSource,
    required LobbyRealtimeDataSource Function(int userId)
    runningGamesDataSource,
  }) : _remoteDataSource = remoteDataSource,
       _updatesDataSource = updatesDataSource,
       _filteredUpdatesDataSource = filteredUpdatesDataSource,
       _runningGamesDataSource = runningGamesDataSource;

  final LobbyRemoteDataSource _remoteDataSource;
  final LobbyRealtimeDataSource _updatesDataSource;
  final LobbyRealtimeDataSource Function(String topic)
  _filteredUpdatesDataSource;
  final LobbyRealtimeDataSource Function(int userId) _runningGamesDataSource;

  @override
  Future<Game> acceptGame(String id) async {
    final response = await _remoteDataSource.acceptGame(id: id);

    return response.toEntity();
  }

  @override
  Future<void> cancelAllChallenges() async {
    await _remoteDataSource.cancelAllChallenges();
  }

  @override
  Future<void> cancelGame(String id) async {
    await _remoteDataSource.cancelGame(id: id);
  }

  @override
  Future<Game> createGame(Game game) async {
    final response = await _remoteDataSource.createGame(game: game);

    return response.toEntity();
  }

  @override
  Future<Game> getGameById(String id) async {
    final response = await _remoteDataSource.getGameById(id: id);

    return response.toEntity();
  }

  @override
  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
  }) async {
    final response = await _remoteDataSource.getGames(
      status: status,
      owner: owner,
      pageNumber: pageNumber,
      pageSize: pageSize,
      sorting: sorting,
    );

    return response.toEntity();
  }

  @override
  Future<Lobby> getMyGames({LobbyStatus? status}) async {
    return await getGames(
      status: status,
      owner: '@me',
      pageNumber: 0,
      pageSize: -1,
      sorting: LobbySorting.awaiting,
    );
  }

  @override
  Stream<Game> watchFilteredUpdates(String topic) {
    return _filteredUpdatesDataSource(
      topic,
    ).watchUpdates().map((game) => game.toEntity());
  }

  @override
  Stream<Game> watchUpdates() {
    return _updatesDataSource.watchUpdates().map((game) => game.toEntity());
  }

  @override
  Stream<IList<GameState>> watchRunningGames(int userId) {
    return _runningGamesDataSource(userId).watchRunningGames().map(
      (games) => games.map((game) => game.toEntity()).toList().lock,
    );
  }
}
