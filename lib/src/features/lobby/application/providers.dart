import 'package:dio/dio.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_realtime_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/datasources/lobby_remote_datasource.dart';
import 'package:playchess2earn/src/features/lobby/data/repositories/lobby_repository_impl.dart';
import 'package:playchess2earn/src/features/lobby/domain/repositories/lobby_repository.dart';
import 'package:playchess2earn/src/features/lobby/domain/usecases/merge_lobby_update.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
LobbyRepository lobbyRepository(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return LobbyRepositoryImpl(
    remoteDataSource: LobbyRemoteDataSource(
      ref.read(restClientProvider(authorized: true)),
      cancelToken: cancelToken,
    ),
    updatesDataSource: LobbyRealtimeDataSource(ref.watch(lobbyChannelProvider)),
    filteredUpdatesDataSource: (topic) =>
        LobbyRealtimeDataSource(ref.watch(lobbyFilterChannelProvider(topic))),
    runningGamesDataSource: (userId) =>
        LobbyRealtimeDataSource(ref.watch(runningGamesChannelProvider(userId))),
  );
}

@riverpod
MergeLobbyUpdateUseCase mergeLobbyUpdateUseCase(Ref ref) =>
    const MergeLobbyUpdateUseCase();
