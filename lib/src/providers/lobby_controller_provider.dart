import 'dart:convert';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:stream_transform/stream_transform.dart';

part 'lobby_controller_provider.g.dart';

@riverpod
Raw<Stream<Game>> lobbyGameUpdates(LobbyGameUpdatesRef ref) {
  final lobbyChannel = ref.watch(lobbyChannelProvider);

  return lobbyChannel.stream.map(
    (frame) {
      final gameModelJson = jsonDecode(frame.body!) as Map<String, dynamic>;
      final gameModel = GameModel.fromJson(gameModelJson);
      final game = gameModel.toEntity();

      return game;
    },
  );
}

@riverpod
class LobbyController extends _$LobbyController {
  static const pageSize = 16;

  Future<Game> createGame(Game game) async {
    return await _lobbyRepo.createGame(game);
  }

  Future<Game> acceptGame(String id) async {
    return await _lobbyRepo.acceptGame(id);
  }

  Future<void> cancelGame(String id) async {
    await _lobbyRepo.cancelGame(id);
  }

  Future<void> firstPage() async {
    final previousState = await future;

    if (previousState.pageNumber == 0) {
      return;
    }

    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      return _lobbyRepo.getGames(
        status: GameStatus.waiting,
        pageNumber: 0,
        pageSize: pageSize,
        sorting: previousState.sorting,
      );
    });
  }

  Future<void> prevPage() async {
    final previousState = await future;

    if (previousState.pageNumber == 0) {
      return;
    }

    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      return _lobbyRepo.getGames(
        status: GameStatus.waiting,
        pageNumber: previousState.pageNumber - 1,
        pageSize: pageSize,
        sorting: previousState.sorting,
      );
    });
  }

  Future<void> nextPage() async {
    final previousState = await future;

    if (previousState.pageNumber == previousState.totalPages - 1) {
      return;
    }

    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      return _lobbyRepo.getGames(
        status: GameStatus.waiting,
        pageNumber: previousState.pageNumber + 1,
        pageSize: pageSize,
        sorting: previousState.sorting,
      );
    });
  }

  Future<void> lastPage() async {
    final previousState = await future;

    if (previousState.pageNumber == previousState.totalPages - 1) {
      return;
    }

    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      return _lobbyRepo.getGames(
        status: GameStatus.waiting,
        pageNumber: previousState.totalPages - 1,
        pageSize: pageSize,
        sorting: previousState.sorting,
      );
    });
  }

  Future<void> sortBy(LobbySorting? sorting) async {
    final previousState = await future;

    state = const AsyncValue.loading();

    state = await AsyncValue.guard(() async {
      return _lobbyRepo.getGames(
        status: GameStatus.waiting,
        pageNumber: previousState.pageNumber,
        pageSize: pageSize,
        sorting: sorting,
      );
    });
  }

  LobbyRepository get _lobbyRepo => ref.read(lobbyRepositoryProvider);

  @override
  Stream<Page<Game, LobbySorting>> build() {
    final lobbyGameUpdates = ref.watch(lobbyGameUpdatesProvider);

    final allGames = Stream.fromFuture(
      _lobbyRepo.getGames(
        status: GameStatus.waiting,
        pageNumber: 0,
        pageSize: pageSize,
      ),
    );

    return allGames.followedBy(lobbyGameUpdates.asyncMap(
      (update) async {
        final previousState = await future;

        if (previousState.content.length < pageSize) {
          return previousState.copyWith(
            content: [
              ...previousState.content,
              update,
            ].lock,
          );
        } else {
          final retained = previousState.content.retainWhere(
            (game) => game.id != update.id,
          );

          if (retained.length == previousState.content.length) {
            // Nothing to update on this page
            return previousState;
          }

          return previousState.copyWith(
            content: [
              ...retained,
              update,
            ].lock,
          );
        }
      },
    ));
  }
}
