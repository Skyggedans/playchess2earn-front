import 'dart:async';

import 'package:playchess2earn/src/features/game/data/mappers/game_mapper.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_realtime_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/mappers/lobby_mapper.dart';
import 'package:playchess2earn/src/features/lobby/domain/entities/lobby.dart';
import 'package:playchess2earn/src/features/lobby/domain/enums/lobby_sorting.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/lobby_status.dart';

class LobbyRepositoryImpl implements LobbyRepository {
  LobbyRepositoryImpl({
    required LobbyRemoteDataSource remoteDataSource,
    required LobbyRealtimeDataSource updatesDataSource,
    required LobbyRealtimeDataSource Function(String topic)
    filteredUpdatesDataSource,
  }) : _remoteDataSource = remoteDataSource,
       _updatesDataSource = updatesDataSource,
       _filteredUpdatesDataSource = filteredUpdatesDataSource;

  final LobbyRemoteDataSource _remoteDataSource;
  final LobbyRealtimeDataSource _updatesDataSource;
  final LobbyRealtimeDataSource Function(String topic)
  _filteredUpdatesDataSource;

  @override
  Future<Game> acceptGame(String id) async {
    final response = await _remoteDataSource.acceptGame(id: id);

    return gameModelToGame(response);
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
    final response = await _remoteDataSource.createGame(
      request: gameToCreateGameRequest(game),
    );

    return gameModelToGame(response);
  }

  @override
  Future<Game> getGameById(String id) async {
    final response = await _remoteDataSource.getGameById(id: id);

    return gameModelToGame(response);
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
      status: gameStatusToGameModelStatus(status ?? .waiting),
      owner: owner,
      pageNumber: pageNumber,
      pageSize: pageSize,
      sort: sorting?.field,
    );

    return lobbyResponseToLobby(response);
  }

  @override
  Future<Lobby> getMyGames({LobbyStatus? status}) async {
    return await getGames(
      status: status,
      owner: '@me',
      pageNumber: 0,
      pageSize: -1,
      sorting: .awaiting,
    );
  }

  @override
  Stream<Game> watchFilteredUpdates(String topic) {
    return _filteredUpdatesDataSource(
      topic,
    ).watchUpdates().map(stompGameModelToGame);
  }

  @override
  Stream<Game> watchUpdates() {
    return _updatesDataSource.watchUpdates().map(stompGameModelToGame);
  }
}
