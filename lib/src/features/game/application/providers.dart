import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_repository_impl.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop.dart';
import 'package:playchess2earn/src/features/game/application/chess/build_game_state_from_bishop_state.dart';
import 'package:playchess2earn/src/features/game/application/chess/enrich_game_state_from_bishop.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_history_to_moves.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/assign_player_side.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/merge_game_state_update.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

@riverpod
GameRepository gameRepository(Ref ref, String gameId) {
  return GameRepositoryImpl(
    realtimeDataSource: GameRealtimeDataSource(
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
      stateChannel: ref.watch(
        sessionStompChannelProvider('/topic/game/$gameId'),
      ),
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
