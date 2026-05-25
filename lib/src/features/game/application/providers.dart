import 'package:bishop/bishop.dart' as bishop;
import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/app/session/providers.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/build_game_state_from_bishop_state.dart';
import 'package:playchess2earn/src/features/game/application/chess/enrich_game_state_from_bishop.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_history_to_moves.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves.dart';
import 'package:playchess2earn/src/features/game/data/api/game_api.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_command_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_command_repository_impl.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_repository_impl.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/assign_player_side.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/merge_game_state_update.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
GameRepository gameRepository(Ref ref, String gameId) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return GameRepositoryImpl(
    remoteDataSource: GameRemoteDataSource(
      GameApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
    realtimeDataSource: GameRealtimeDataSource(
      ref.watch(stompChannelProvider('/topic/game/$gameId')),
    ),
  );
}

@riverpod
GameCommandRepository gameCommandRepository(Ref ref, String gameId) {
  return GameCommandRepositoryImpl(
    realtimeDataSource: GameCommandRealtimeDataSource(
      interactionChannel: ref.watch(
        authorizedStompChannelProvider(
          '/app/game/$gameId/interaction',
          subscribe: false,
        ),
      ),
      moveChannel: ref.watch(
        authorizedStompChannelProvider(
          '/app/game/$gameId/move',
          subscribe: false,
        ),
      ),
    ),
    gameId: gameId,
  );
}

@riverpod
GameCommandsUseCase gameCommandsUseCase(Ref ref, String gameId) {
  return GameCommandsUseCase(
    gameCommandRepository: ref.read(gameCommandRepositoryProvider(gameId)),
  );
}

@riverpod
MapBishopHistoryToMovesUseCase mapBishopHistoryToMovesUseCase(Ref ref) =>
    const MapBishopHistoryToMovesUseCase();

@riverpod
MapBishopLegalMovesUseCase mapBishopLegalMovesUseCase(Ref ref) =>
    const MapBishopLegalMovesUseCase();

@riverpod
ApplyMoveOrUndoToBishopUseCase applyMoveOrUndoToBishopUseCase(Ref ref) =>
    const ApplyMoveOrUndoToBishopUseCase();

@riverpod
MergeGameStateUpdateUseCase mergeGameStateUpdateUseCase(Ref ref) =>
    const MergeGameStateUpdateUseCase();

@riverpod
AssignPlayerSideUseCase assignPlayerSideUseCase(Ref ref) =>
    const AssignPlayerSideUseCase();

@riverpod
EnrichGameStateFromBishopUseCase enrichGameStateFromBishopUseCase(Ref ref) {
  return EnrichGameStateFromBishopUseCase(
    mapHistoryToMoves: ref.read(mapBishopHistoryToMovesUseCaseProvider),
    mapLegalMoves: ref.read(mapBishopLegalMovesUseCaseProvider),
  );
}

@riverpod
BuildGameStateFromBishopStateUseCase buildGameStateFromBishopStateUseCase(
  Ref ref,
) => const BuildGameStateFromBishopStateUseCase();

@riverpod
Future<Game> gameById(Ref ref, String gameId) async {
  final gameRepository = ref.watch(gameRepositoryProvider(gameId));

  return await gameRepository.getById(gameId);
}

@riverpod
Raw<Future<bishop.Game>> bishopGame(Ref ref, String gameId, int time) async {
  final game = await ref.watch(gameByIdProvider(gameId).future);

  return bishop.Game(
    variant: mapGameVariantToBishopVariant(game.variant),
    zobristSeed: bishop.Bishop.defaultSeed + time,
  );
}

@riverpod
class BishopNavigator extends _$BishopNavigator {
  void handleGameUpdated(bishop.Game game) {
    state = bishop.GameNavigator(game: game, startAtEnd: true);
  }

  @override
  bishop.GameNavigator build(String gameId) {
    return bishop.GameNavigator();
  }
}
