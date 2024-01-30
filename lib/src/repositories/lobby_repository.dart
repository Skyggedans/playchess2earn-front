import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/enums/enums.dart';

class LobbyRepository {
  LobbyRepository(this.ref) {
    // ref.onDispose(() => _cancelToken.cancel());
  }

  final Ref ref;

  final _cancelToken = CancelToken();

  RestClient get restClient => ref.read(restClientProvider());

  RestClient get restClientAuthorized =>
      ref.read(restClientProvider(authorized: true));

  Future<Game> getGameById(String id) async {
    final response = await restClientAuthorized.getGameById(
      id: id,
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<Lobby> getGames({
    LobbyStatus? status,
    String? owner,
    int? pageNumber,
    int? pageSize,
    LobbySorting? sorting,
  }) async {
    final response = await restClientAuthorized.getGames(
      status: gameStatusToGameModelStatus(status ?? LobbyStatus.waiting),
      owner: owner,
      page: pageNumber,
      size: pageSize,
      sort: sorting?.field,
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<Lobby> getMyGames({
    LobbyStatus? status,
  }) async {
    return await getGames(
      status: status,
      owner: '@me',
      pageNumber: 0,
      pageSize: -1,
      sorting: LobbySorting.awaiting,
    );
  }

  Future<Game> createGame(Game game) async {
    final response = await restClientAuthorized.createGame(
      request: CreateGameRequest.fromEntity(game),
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<Game> acceptGame(String id) async {
    final response = await restClientAuthorized.acceptGame(
      id: id,
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<void> cancelGame(String id) async {
    await restClientAuthorized.cancelGame(
      id: id,
      cancelToken: _cancelToken,
    );
  }

  Future<void> cancelAllChallenges() async {
    await restClientAuthorized.cancelAllChallenges(cancelToken: _cancelToken);
  }
}
