import 'dart:convert';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:playchess2earn/src/entities/entities.dart';
import 'package:playchess2earn/src/enums/enums.dart';
import 'package:playchess2earn/src/models/models.dart';
import 'package:playchess2earn/src/providers/providers.dart';
import 'package:playchess2earn/src/repositories/repositories.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:stream_transform/stream_transform.dart';

part 'lobby.g.dart';

const pageSize = 16;

@riverpod
LobbyRepository lobbyRepository(LobbyRepositoryRef ref) => LobbyRepository(ref);

@riverpod
Future<Game> gameById(GameByIdRef ref, String gameId) async {
  final lobbyRepo = ref.watch(lobbyRepositoryProvider);

  return await lobbyRepo.getGameById(gameId);
}

@riverpod
Raw<Stream<Game>> lobbyUpdates(LobbyUpdatesRef ref) {
  final lobbyChannel = ref.watch(lobbyChannelProvider);

  return lobbyChannel.stream.map(
    (frame) {
      final gameModelJson = jsonDecode(frame.body!) as Map<String, dynamic>;
      final gameModel = StompGameModel.fromJson(gameModelJson);
      final game = gameModel.toEntity();

      return game;
    },
  );
}

@riverpod
Raw<Stream<Game>> lobbyFilteredUpdates(
    LobbyFilteredUpdatesRef ref, String topic) {
  final lobbyFilterChannel = ref.watch(lobbyFilterChannelProvider(topic));

  return lobbyFilterChannel.stream.map(
    (frame) {
      final gameModelJson = jsonDecode(frame.body!) as Map<String, dynamic>;
      final gameModel = StompGameModel.fromJson(gameModelJson);
      final game = gameModel.toEntity();

      return game;
    },
  );
}

@riverpod
class LobbyController extends _$LobbyController {
  LobbyRepository get _lobbyRepo => ref.read(lobbyRepositoryProvider);

  Future<Game> acceptGame(String id) async {
    final game = await _lobbyRepo.acceptGame(id);

    ref.read(routerProvider).go('/game/$id');

    return game;
  }

  Future<void> cancelGame(String id) async {
    await _lobbyRepo.cancelGame(id);
  }

  Future<Game> createGame(Game game) async {
    return await _lobbyRepo.createGame(game);
  }

  Future<void> firstPage() async {
    final previousState = await state;

    if (previousState.page.number == 0) {
      return;
    }

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: 0,
      pageSize: pageSize,
      sorting: previousState.page.sorting,
    );
  }

  Future<void> lastPage() async {
    final previousState = await state;

    if (previousState.page.number == previousState.page.totalPages - 1) {
      return;
    }

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: previousState.page.totalPages - 1,
      pageSize: pageSize,
      sorting: previousState.page.sorting,
    );
  }

  Future<void> nextPage() async {
    final previousState = await state;

    if (previousState.page.number == previousState.page.totalPages - 1) {
      return;
    }

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: previousState.page.number + 1,
      pageSize: pageSize,
      sorting: previousState.page.sorting,
    );
  }

  Future<void> prevPage() async {
    final previousState = await state;

    if (previousState.page.number == 0) {
      return;
    }

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: previousState.page.number - 1,
      pageSize: pageSize,
      sorting: previousState.page.sorting,
    );
  }

  Future<void> sortBy(LobbySorting? sorting) async {
    final previousState = await state;

    state = _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: previousState.page.number,
      pageSize: pageSize,
      sorting: sorting,
    );
  }

  @override
  Raw<Future<Lobby>> build() async {
    ref.watch(lobbyRepositoryProvider);

    return await _lobbyRepo.getGames(
      status: LobbyStatus.waiting,
      pageNumber: 0,
      pageSize: pageSize,
    );
  }
}

@riverpod
Stream<Lobby> lobby(LobbyRef ref) async* {
  final lobby = await ref.watch(lobbyControllerProvider);

  yield lobby;

  final lobbyFilteredUpdates =
      ref.watch(lobbyFilteredUpdatesProvider(lobby.filteredTopic));
  final lobbyUpdates = ref.watch(lobbyUpdatesProvider);
  var previousState = lobby;

  // await for (final update in lobbyFilteredUpdates) {
  //   if (previousState.page.content.length < pageSize) {
  //     final state = previousState.copyWith(
  //       page: previousState.page.copyWith(
  //         content: [
  //           ...previousState.page.content,
  //           update,
  //         ].lock,
  //       ),
  //     );

  //     previousState = state;

  //     yield state;
  //   } else {
  //     final retained = previousState.page.content.retainWhere(
  //       (game) => game.id != update.id,
  //     );

  //     if (retained.length < previousState.page.content.length) {
  //       final state = previousState.copyWith(
  //           page: previousState.page.copyWith(
  //         content: [
  //           ...retained,
  //           update,
  //         ].lock,
  //       ));

  //       previousState = state;

  //       yield state;
  //     }
  //   }
  // }

  await for (final (filteredUpdate, update)
      in lobbyFilteredUpdates.combineLatest(
          lobbyUpdates, (filteredUpdate, update) => (filteredUpdate, update))) {
    if (previousState.page.content.length < pageSize) {
      final state = previousState.copyWith(
        page: previousState.page.copyWith(
          content: [
            ...previousState.page.content,
            filteredUpdate,
          ].lock,
        ),
      );

      previousState = state;

      yield state;
    } else {
      final retained = previousState.page.content.retainWhere(
        (game) => game.id != filteredUpdate.id,
      );

      if (retained.length < previousState.page.content.length) {
        final state = previousState.copyWith(
            page: previousState.page.copyWith(
          content: [
            ...retained,
            filteredUpdate,
          ].lock,
        ));

        previousState = state;

        yield state;
      }
    }
  }
}
