import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_repository_impl.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/apply_move_or_undo_to_bishop.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/assign_player_side.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/build_game_state_from_bishop_state.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/enrich_game_state_from_bishop.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/map_bishop_history_to_moves.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/map_bishop_legal_moves.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/merge_game_state_update.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/watch_running_games_for_user.dart';
import 'package:playchess2earn/src/features/lobby/application/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
GameRepository gameRepository(Ref ref, String gameId) {
  return GameRepositoryImpl(
    realtimeDataSource: GameRealtimeDataSource(
      moveChannel: ref.watch(gameMoveChannelProvider(gameId)),
      stateChannel: ref.watch(gameStateChannelProvider(gameId)),
    ),
    gameId: gameId,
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
WatchRunningGamesForUserUseCase watchRunningGamesForUserUseCase(Ref ref) {
  return WatchRunningGamesForUserUseCase(
    lobbyRepository: ref.read(lobbyRepositoryProvider),
  );
}
