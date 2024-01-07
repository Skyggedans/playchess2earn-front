import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:playchess2earn/src/api/api.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/types/types.dart';

class LobbyRepository {
  LobbyRepository(
    this.ref, {
    required this.stompChannel,
  }) {
    // ref.onDispose(() => _cancelToken.cancel());
  }

  final Ref ref;
  final StompClientChannel stompChannel;

  final _cancelToken = CancelToken();

  RestClient get restClient => ref.read(restClientProvider());

  RestClient get restClientAuthorized =>
      ref.read(restClientProvider(authorized: true));

  Stream<Game> get gameUpdates {
    return stompChannel.stream.map(
      (frame) {
        final gameModelJson = jsonDecode(frame.body!) as Map<String, dynamic>;
        final gameModel = GameModel.fromJson(gameModelJson);
        final game = gameModel.toEntity();

        return game;
      },
    );
  }

  Future<Game> getGameById(String id) async {
    final response = await restClient.getGameById(
      id: id,
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<IList<Game>> getGamesByStatus(GameStatus status) async {
    final response = await restClientAuthorized.getGamesByStatus(
      status: switch (status) {
        GameStatus.waiting => LobbyStatus.WAIT,
        GameStatus.accepted => LobbyStatus.ACCEPTED,
        GameStatus.canceled => LobbyStatus.CANCELED,
      },
      cancelToken: _cancelToken,
    );

    return response.map((model) => model.toEntity()).toList().lock;
  }

  Future<Game> createGame(Game game) async {
    final response = await restClientAuthorized.createGame(
      request: CreateGameRequest.fromEntity(game),
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<Game> acceptGame(String id) async {
    final response = await restClient.acceptGame(
      id: id,
      cancelToken: _cancelToken,
    );

    return response.toEntity();
  }

  Future<void> cancelGame(String id) async {
    await restClient.cancelGame(
      id: id,
      cancelToken: _cancelToken,
    );
  }

  Future<void> cancelAllChallenges() async {
    await restClient.cancelAllChallenges(cancelToken: _cancelToken);
  }

  void testSend() {
    stompChannel.sink.add(
      (
        '/app/message/event',
        body: jsonEncode(
          {
            'message': 'test',
          },
        ),
        binaryBody: null,
        headers: null,
      ),
    );
  }
}
