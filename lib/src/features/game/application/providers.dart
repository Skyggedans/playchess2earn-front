import 'dart:async';

import 'package:bishop/bishop.dart' as bishop;
import 'package:dio/dio.dart';
import 'package:playchess2earn/app_config.dart';
import 'package:playchess2earn/src/core/diagnostics/client_error_report.dart';
import 'package:playchess2earn/src/core/diagnostics/providers/client_error_sink.dart';
import 'package:playchess2earn/src/core/network/providers/api.dart';
import 'package:playchess2earn/src/core/network/providers/stomp.dart';
import 'package:playchess2earn/src/features/analysis/integration/application.dart'
    show AnalysisVariation;
import 'package:playchess2earn/src/features/game/application/chess/anticipate_own_move_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/build_game_state_from_bishop_state_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/check_board_against_frame_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/enrich_game_state_from_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_history_to_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_drops_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/game_sound_controller.dart';
import 'package:playchess2earn/src/features/game/data/api/complaint_api.dart';
import 'package:playchess2earn/src/features/game/data/api/game_api.dart';
import 'package:playchess2earn/src/features/game/data/api/game_rounds_api.dart';
import 'package:playchess2earn/src/features/game/data/api/head_to_head_api.dart';
import 'package:playchess2earn/src/features/game/data/api/spectators_api.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_command_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_presence_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/game_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/spectators_realtime_datasource.dart';
import 'package:playchess2earn/src/features/game/data/datasources/spectators_remote_datasource.dart';
import 'package:playchess2earn/src/features/game/data/mappers/game_round_mapper.dart';
import 'package:playchess2earn/src/features/game/data/mappers/head_to_head_mapper.dart';
import 'package:playchess2earn/src/features/game/data/repositories/dispute_repository_impl.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_command_repository_impl.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_presence_repository_impl.dart';
import 'package:playchess2earn/src/features/game/data/repositories/game_repository_impl.dart';
import 'package:playchess2earn/src/features/game/data/repositories/spectators_repository_impl.dart';
import 'package:playchess2earn/src/features/game/data/sounds/audioplayers_game_sound_output.dart';
import 'package:playchess2earn/src/features/game/data/sounds/preferred_game_sound_player.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_presence_repository.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_repository.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/spectators_repository.dart';
import 'package:playchess2earn/src/features/game/domain/sounds/game_sound.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/assign_player_side_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/cancel_waiting_game_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/fetch_spectators_snapshot_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/file_dispute_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/get_game_by_id_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/merge_game_state_update_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/request_game_snapshot_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/watch_game_presence_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/watch_game_state_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/watch_spectators_use_case.dart';
import 'package:playchess2earn/src/features/lobby/integration/lobby_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/infrastructure/session/providers.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'providers.g.dart';

/// What plays the board's sounds: the set and volume this device chose
/// (EG-801), read at every sound. Kept alive: its players are made on first
/// use, and a sound must not wait for one to be made again on every board.
@Riverpod(keepAlive: true)
GameSoundPlayer gameSoundPlayer(Ref ref) {
  final output = AudioplayersGameSoundOutput();

  ref.onDispose(output.dispose);

  return PreferredGameSoundPlayer(
    output: output,
    preference: () => ref.read(gameSoundControllerProvider),
  );
}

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
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return GameCommandRepositoryImpl(
    // Claiming a forfeit settles money, so it needs the token-carrying dio —
    // the plain one the read path uses would come back unauthorized.
    remoteDataSource: GameRemoteDataSource(
      GameApi(ref.read(authorizedDioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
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

/// Binds the use case's cancellation port to the lobby's integration adapter
/// (a waiting game is a lobby entry — cancelling it removes it from the lobby's
/// waiting list), then lets go of the capture held for the table: a Full
/// table's screen stays shared for as long as it waits, and nothing waits any
/// more. A cancel the server refuses — the game has started — keeps it for
/// the game's room.
///
/// Holds itself up for the length of the cancel. The game controller reads
/// this rather than watching it, so nothing else keeps it up past the
/// request's first frame, and both the lobby's refresh and the release run on
/// this ref once the server has answered.
@riverpod
CancelWaitingGameUseCase cancelWaitingGameUseCase(Ref ref) {
  return CancelWaitingGameUseCase(
    cancelGame: (gameId) async {
      final keepAlive = ref.keepAlive();

      try {
        await cancelLobbyGame(ref, gameId);
        await releaseCaptureFor(ref, gameId);
      } finally {
        keepAlive.close();
      }
    },
  );
}

@riverpod
MapBishopHistoryToMovesUseCase mapBishopHistoryToMovesUseCase(Ref ref) =>
    const MapBishopHistoryToMovesUseCase();

@riverpod
MapBishopLegalMovesUseCase mapBishopLegalMovesUseCase(Ref ref) =>
    const MapBishopLegalMovesUseCase();

@riverpod
MapBishopLegalDropsUseCase mapBishopLegalDropsUseCase(Ref ref) =>
    const MapBishopLegalDropsUseCase();

@riverpod
ApplyMoveOrUndoToBishopUseCase applyMoveOrUndoToBishopUseCase(Ref ref) =>
    const ApplyMoveOrUndoToBishopUseCase();

@riverpod
CheckBoardAgainstFrameUseCase checkBoardAgainstFrameUseCase(Ref ref) {
  return CheckBoardAgainstFrameUseCase(
    applyMoveOrUndo: ref.read(applyMoveOrUndoToBishopUseCaseProvider),
  );
}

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
    mapLegalDrops: ref.read(mapBishopLegalDropsUseCaseProvider),
  );
}

@riverpod
AnticipateOwnMoveUseCase anticipateOwnMoveUseCase(Ref ref) {
  return AnticipateOwnMoveUseCase(
    enrich: ref.read(enrichGameStateFromBishopUseCaseProvider),
  );
}

@riverpod
BuildGameStateFromBishopStateUseCase buildGameStateFromBishopStateUseCase(
  Ref ref,
) => const BuildGameStateFromBishopStateUseCase();

@riverpod
WatchGameStateUseCase watchGameStateUseCase(Ref ref, String gameId) {
  // watch (not read): a stream use case whose repo holds the /topic/game STOMP
  // subscription — it must stay alive while a consumer watches this provider.
  return WatchGameStateUseCase(
    repository: ref.watch(gameRepositoryProvider(gameId)),
  );
}

@riverpod
RequestGameSnapshotUseCase requestGameSnapshotUseCase(Ref ref, String gameId) {
  // watch (not read): the snapshot must be asked of the repository that holds
  // the live subscription, not one that was disposed with a rebuilt feed.
  return RequestGameSnapshotUseCase(
    repository: ref.watch(gameRepositoryProvider(gameId)),
  );
}

@riverpod
GetGameByIdUseCase getGameByIdUseCase(Ref ref, String gameId) {
  // watch (not read): the repo cancels its in-flight HTTP request on dispose,
  // so it must stay alive across getById.
  return GetGameByIdUseCase(
    repository: ref.watch(gameRepositoryProvider(gameId)),
  );
}

@riverpod
Future<Game> gameById(Ref ref, String gameId) =>
    ref.watch(getGameByIdUseCaseProvider(gameId)).call(gameId: gameId);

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

  /// Shows a move list the board does not hold: the player's own move, ahead
  /// of the server's answer to it.
  void show(bishop.GameNavigator navigator) => state = navigator;

  @override
  bishop.GameNavigator build(String gameId) {
    return bishop.GameNavigator();
  }
}

@riverpod
class GameStateFeed extends _$GameStateFeed {
  /// Whether this game's payout has already been read back into the balance —
  /// every later frame carries the same settlement, and refetching on each one
  /// would hammer the wallet for nothing.
  bool _hasRefreshedBalance = false;

  /// The `(round, ply)` a board desync was last acted on: one report and at
  /// most one snapshot per ply. A board that cannot be repaired — a notation
  /// the client does not resolve — disagrees with every frame of the ply,
  /// and without this it would ask for a snapshot per frame, and report
  /// each one.
  (int, int?)? _handledDesync;

  /// The last state the server's frames built, and the board they built it
  /// on: what the player's own move is played over, and what it gives way to.
  GameState? _confirmed;
  bishop.Game? _board;

  /// The player's own move, on the board ahead of the server's answer: the
  /// round and the ply it is, in bishop's algebraic, made at [at].
  ({int round, int ply, String algebraic, DateTime at})? _ahead;

  /// Plays the player's own move [algebraic] on the board now, without
  /// waiting for the server's answer (EG-798).
  ///
  /// The move goes out over the socket and comes back a round trip later;
  /// until then the piece sat where it was put with nothing else moving.
  /// Only the player's own move, on their own turn, in a live game, over the
  /// board the last frame left — a spectator's board, and the opponent's
  /// moves, still wait for the server. The frame for this ply then confirms
  /// it, and one that says otherwise, or a refusal, takes it back.
  void anticipate(String algebraic) {
    final confirmed = _confirmed;
    final board = _board;

    if (confirmed == null || board == null || _ahead != null) return;

    final isMyTurn =
        !confirmed.isSpectator &&
        confirmed.ownSide != null &&
        confirmed.ownSide == confirmed.currentSide &&
        (confirmed.status?.isLive ?? false);

    // Mid-frame the board may already hold a ply the state does not.
    final isLevel = board.history.length == confirmed.history.length + 1;

    if (!isMyTurn || !isLevel) return;

    final at = DateTime.now();
    final ahead = _anticipate(confirmed, board, algebraic, at);

    if (ahead == null) return;

    _ahead = (
      round: confirmed.currentRoundNumber,
      ply: board.history.length,
      algebraic: algebraic,
      at: at,
    );

    ref.read(bishopNavigatorProvider(gameId).notifier).show(ahead.navigator);
    state = AsyncData(ahead.state);
  }

  /// Takes the player's own move back off the board: the server refused it.
  void withdrawAnticipated() {
    final confirmed = _confirmed;
    final board = _board;

    if (_ahead == null) return;

    _ahead = null;

    if (board != null) {
      ref
          .read(bishopNavigatorProvider(gameId).notifier)
          .handleGameUpdated(board);
    }

    if (confirmed != null) state = AsyncData(confirmed);
  }

  AnticipatedMove? _anticipate(
    GameState base,
    bishop.Game board,
    String algebraic,
    DateTime at,
  ) => ref
      .read(anticipateOwnMoveUseCaseProvider)
      .call(base: base, bishopGame: board, algebraic: algebraic, now: at);

  /// What the board shows once [confirmed] is the server's state: the
  /// player's own move still on top while the frames have not reached its
  /// ply — an evaluation of the ply before, an offer, a clock — and the
  /// server's state once they have, or once one says the move is not coming:
  /// a snapshot without it, a takeback, a new round, the end of the game.
  GameState _reconcile(
    GameState confirmed,
    GameState frame,
    bishop.Game board,
  ) {
    final ahead = _ahead;

    if (ahead == null) return confirmed;

    final isStillAhead =
        confirmed.currentRoundNumber == ahead.round &&
        confirmed.history.length < ahead.ply &&
        frame.moves.isEmpty &&
        confirmed.status != .moveReverted &&
        (confirmed.status?.isLive ?? false);

    final replayed = isStillAhead
        ? _anticipate(confirmed, board, ahead.algebraic, ahead.at)
        : null;

    if (replayed == null) {
      _ahead = null;

      return confirmed;
    }

    ref.read(bishopNavigatorProvider(gameId).notifier).show(replayed.navigator);

    return replayed.state;
  }

  @override
  Stream<GameState> build(String gameId) async* {
    // A move still ahead of the server is not what a rebuild starts over
    // from: the last state the server built is.
    final resumed = _ahead == null ? null : _confirmed;

    _ahead = null;

    // Load the lobby game eagerly on page open. The Bishop game needs this
    // data, and waiting for the first websocket state before fetching it makes
    // the page fragile when the initial websocket event is delayed.
    await ref.watch(gameByIdProvider(gameId).future);

    final watchGameState = ref.watch(watchGameStateUseCaseProvider(gameId));
    final requestSnapshot = ref.watch(
      requestGameSnapshotUseCaseProvider(gameId),
    );

    final applyMoveOrUndo = ref.read(applyMoveOrUndoToBishopUseCaseProvider);
    final checkBoard = ref.read(checkBoardAgainstFrameUseCaseProvider);
    final mergeUpdate = ref.read(mergeGameStateUpdateUseCaseProvider);
    final enrichFromBishop = ref.read(enrichGameStateFromBishopUseCaseProvider);
    final assignPlayerSide = ref.read(assignPlayerSideUseCaseProvider);

    ref.listen(currentUserProvider, (_, next) {
      final currentState = state.value;

      if (next.hasValue && currentState != null) {
        state = AsyncData(assignPlayerSide(currentState, next.value));
      }
    });

    // The last frame merged by THIS build. Kept here rather than read back via
    // `future`: awaiting the provider's own future from inside the stream that
    // completes it deadlocked the feed after every rebuild (the page's Retry),
    // and a refused command's error in the stream made that await throw for
    // every frame after it — the board froze on its last position both times.
    GameState? previous = resumed;

    // A frame from a round the board has already left — round 1's last
    // evaluation, published while the board was still round 1 and delivered
    // after the rematch's frames overtook it — is not news. Merged, it would
    // read as a round change back: the last ending on the card again, the
    // board swapped for the old round's, and a desync report for a board
    // that was right. Every frame carries its round; one without says 0.
    bool isBehind(GameState incoming) {
      final held = (previous ?? state.value)?.currentRoundNumber ?? 0;

      return incoming.currentRoundNumber > 0 &&
          incoming.currentRoundNumber < held;
    }

    yield* watchGameState().where((frame) => !isBehind(frame)).asyncMap((
      gameState,
    ) async {
      final bishopGame = await ref.watch(
        bishopGameProvider(gameId, gameState.currentRoundNumber),
      );

      // A rebuild starts over with the state it held, not from nothing.
      final previousState = previous ?? state.value;

      // A round's first frame says where its board starts; a Chess960 board
      // built from the variant alone would start somewhere else.
      applyMoveOrUndo.seed(bishopGame, gameState);

      GameState newState;

      if (previousState != null) {
        // A rebuilt feed can meet a board that was disposed along with it:
        // replay what this round already held before applying the frame.
        if (previousState.currentRoundNumber == gameState.currentRoundNumber) {
          applyMoveOrUndo.sync(bishopGame, previousState.history);
        }

        applyMoveOrUndo(
          bishopGame: bishopGame,
          incoming: gameState,
          previous: previousState,
        );

        newState = mergeUpdate(previous: previousState, incoming: gameState);
      } else {
        // The first frame: bring the board level with the snapshot.
        applyMoveOrUndo.sync(bishopGame, gameState.moves);

        newState = gameState;
      }

      // Here, and not later: `gameState.fen` is still the server's board,
      // and the enrichment below replaces it with the client's.
      final desync = checkBoard(bishopGame: bishopGame, incoming: gameState);

      if (desync != null) {
        _handleDesync(desync, requestSnapshot);
      }

      ref
          .read(bishopNavigatorProvider(gameId).notifier)
          .handleGameUpdated(bishopGame);

      // The times of this round's plies, as far as earlier frames said: the
      // enrichment rebuilds the list from the board, which knows none. A new
      // round starts with none — its plies reuse the numbers.
      final knownTimes =
          previousState?.currentRoundNumber == gameState.currentRoundNumber
          ? {
              for (final move in previousState!.history)
                if (move.number != null && move.playedAtMs != null)
                  move.number!: move.playedAtMs!,
            }
          : const <int, int>{};

      newState = enrichFromBishop(
        state: newState,
        bishopGame: bishopGame,
        knownTimes: knownTimes,
      );

      final authUser = await ref.read(currentUserProvider.future);

      newState = assignPlayerSide(newState, authUser);

      // The game just paid out: the balance in hand is now the one from before
      // the settlement, in the header pill and in the result card's "balance
      // now" line alike. Refetch it rather than show the player a stale number
      // next to the money they were told they won.
      if (newState.isSettled == true && !_hasRefreshedBalance) {
        _hasRefreshedBalance = true;

        ref.invalidate(walletBalanceProvider);
      }

      // A rematch round settles again on the same page; arm the refresh for
      // it once the board is live, or the second payout leaves the pill stale.
      if (newState.status?.isFinished == false) {
        _hasRefreshedBalance = false;
      }

      // A staked round that has just started escrowed both stakes again
      // (GR-SCORE-08): the balance in hand still counts this player's stake as
      // available. Read it again, once per round.
      final isStakedRoundStart =
          previousState != null &&
          gameState.currentRoundNumber > previousState.currentRoundNumber &&
          !(newState.lobbyGame?.bet.isZero ?? true);

      if (isStakedRoundStart) ref.invalidate(walletBalanceProvider);

      previous = newState;
      _confirmed = newState;
      _board = bishopGame;

      return _reconcile(newState, gameState, bishopGame);
    });
  }

  void _handleDesync(
    BoardDesync desync,
    RequestGameSnapshotUseCase requestSnapshot,
  ) {
    final key = (desync.round, desync.ply);

    if (key == _handledDesync) return;

    _handledDesync = key;

    ref
        .read(clientErrorSinkProvider)
        .report(
          ClientErrorReport.fromError(
            .realtime,
            desync.message,
            null,
            source: 'game:frames',
          ),
        );

    if (!desync.isRepaired) {
      requestSnapshot();
    }
  }
}

/// Whether the game-over popup has been dismissed for the current finished
/// game, revealing the inline analysis underneath. Lives in a provider (not
/// widget state) so it survives the responsive layout swapping the board's
/// subtree, and resets when the game leaves a terminal state — e.g. a rematch
/// starts on the same game id — or when a rematch offer arrives: the offer
/// keeps the finished status, and the only Accept and Decline are on the card,
/// so a pair whose card was closed had no way to take it up short of a reload.
@riverpod
class ResultPopupDismissed extends _$ResultPopupDismissed {
  @override
  bool build(String gameId) {
    ref.listen(gameStateFeedProvider(gameId), (prev, next) {
      final status = next.value?.status;

      if (status != null && !status.isFinished) {
        state = false;
      }

      // Only for the player the offer is addressed to: the offerer has
      // nothing on the card to do but wait, and a spectator nothing at all.
      final game = next.value;

      final ownNickname = switch (game?.ownSide) {
        .white => game?.whitePlayerNickname,
        .black => game?.blackPlayerNickname,
        null => null,
      };

      final isOfferToMe =
          game?.rematchOffered == true &&
          prev?.value?.rematchOffered != true &&
          game?.isSpectator == false &&
          game?.offerNickname != ownNickname;

      if (isOfferToMe) {
        state = false;
      }
    });

    return false;
  }

  void dismiss() => state = true;
}

/// The rounds of a finished game (rematch series) — result per round for the
/// history dropdown and each round's final position for the analysis board's
/// fallback while its deeper pass is still running.
@riverpod
Future<List<GameRound>> gameRounds(Ref ref, String gameId) async {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  final api = GameRoundsApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl);
  final rounds = await api.getRounds(gameId: gameId, cancelToken: cancelToken);

  return rounds.map(gameRoundModelToGameRound).toList();
}

/// How long the "your opponent is back" note stays up before retiring itself.
///
/// Long enough to be read after glancing away from the board, short enough that
/// it is gone by the time it stops being news.
const _opponentBackNoticeFor = Duration(seconds: 8);

/// Whether the opponent has just come back to the board.
///
/// The offline banner disappears in the same frame the server says they are
/// back, so the return had no moment of its own — the player only ever saw the
/// warning vanish. This latches that edge and lets go of it again, mirroring
/// `GameConnectionState.isRestoredNoticeVisible`, which does the same for this
/// player's own reconnection.
@riverpod
class OpponentBackNotice extends _$OpponentBackNotice {
  Timer? _timer;
  bool _wasOffline = false;

  @override
  bool build(String gameId) {
    ref.onDispose(() => _timer?.cancel());

    ref.listen(gamePresenceFeedProvider(gameId), (_, next) {
      final presence = next.value;
      final ownSide = ref.read(gameStateFeedProvider(gameId)).value?.ownSide;

      if (presence == null || ownSide == null) return;

      if (!presence.isOnline(ownSide.opposite)) {
        _wasOffline = true;
        _timer?.cancel();
        state = false;

        return;
      }

      if (!_wasOffline) return;

      _wasOffline = false;
      _timer?.cancel();
      _timer = Timer(_opponentBackNoticeFor, () => state = false);
      state = true;
    });

    return false;
  }

  void dismiss() {
    _timer?.cancel();
    state = false;
  }
}

/// Whether the board is being shown from the other side.
///
/// A provider rather than widget state: the flip button sits in the move card
/// and the board in the middle column, so they are sibling subtrees with no
/// shared ancestor to hold a `useState` — and the responsive layout swaps those
/// subtrees out from under any local state anyway. [ResultPopupDismissed] is
/// here for the same reason.
@riverpod
class BoardFlipped extends _$BoardFlipped {
  @override
  bool build(String gameId) => false;

  void toggle() => state = !state;
}

/// Every board the two players at this game have finished against each other.
///
/// Not gated on the game being over: the record is about their past meetings,
/// so it reads the same during play. The server resolves both players from the
/// game id and expresses every row in this board's colours.
@riverpod
Future<HeadToHead> headToHead(Ref ref, String gameId) async {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  final api = HeadToHeadApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl);

  final record = await api.getHeadToHead(
    gameId: gameId,
    cancelToken: cancelToken,
  );

  return headToHeadModelToHeadToHead(record);
}

/// Which round + ply the post-game analysis is showing. `round`/`ply` are null
/// until chosen — consumers resolve them to the current round and the last ply.
/// Selecting a round resets the ply to that round's end.
///
/// [variation] is an engine line the board shows in place of the game, opened
/// from a note of the analysis (EG-796). It lives on the cursor so that every
/// move of the cursor along the game — a move, the graph, the pager, another
/// round — leaves the line and puts the game back on the board.
class AnalysisCursorState {
  const AnalysisCursorState({this.round, this.ply, this.variation});

  final int? round;
  final int? ply;
  final AnalysisVariation? variation;
}

@riverpod
class AnalysisCursor extends _$AnalysisCursor {
  @override
  AnalysisCursorState build(String gameId) => const AnalysisCursorState();

  void selectRound(int round) => state = AnalysisCursorState(round: round);

  /// Opens the analysis on [round] — the one a link named (`/<id>?round=n`,
  /// from a row of the profile's history, which lists rounds: EG-490) —
  /// instead of the series' last.
  ///
  /// Only over a finished match that had that round: a live board has no
  /// analysis to point. A round already picked by hand stays picked. The page
  /// asks once, with the first state it saw (see `GamePage`), so a link never
  /// lies in wait to pull the analysis off the round that ends later.
  void openLinkedRound(int round, GameState game) {
    final isFinished = game.status?.isFinished ?? false;
    final isPlayed = round >= 1 && round <= game.currentRoundNumber;

    if (!isFinished || !isPlayed || state.round != null) return;

    state = AnalysisCursorState(round: round);
  }

  void go(int ply) => state = AnalysisCursorState(round: state.round, ply: ply);

  /// Puts [variation] on the board, with the cursor on the ply before the one
  /// it is the alternative to: the position the line starts from, so the next
  /// move of the game from there is the one that was played.
  void explore(AnalysisVariation variation) => state = AnalysisCursorState(
    round: state.round,
    ply: variation.ply - 1,
    variation: variation,
  );
}

@riverpod
SpectatorsRepository spectatorsRepository(Ref ref, String gameId) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  final topic = '/topic/game/$gameId/spectators';
  final authUserAsync = ref.watch(currentUserProvider);

  final isSignedIn =
      authUserAsync.hasValue && authUserAsync.requireValue != null;

  // The backend derives presence from the SUBSCRIBE's authenticated session,
  // so a signed-in viewer must subscribe over the authorized (tokened) channel
  // — otherwise the server sees an anonymous session and can't list them.
  // Anonymous viewers fall back to the plain channel: they still read the
  // public list, they just aren't tracked themselves.
  final channel = isSignedIn
      ? ref.watch(authorizedStompChannelProvider(topic))
      : ref.watch(stompChannelProvider(topic));

  return SpectatorsRepositoryImpl(
    realtimeDataSource: SpectatorsRealtimeDataSource(channel),
    remoteDataSource: SpectatorsRemoteDataSource(
      // The snapshot is a public read; use the plain dio so an anonymous
      // viewer doesn't trip the auth token-refresh interceptor.
      SpectatorsApi(ref.read(dioProvider), baseUrl: AppConfig.baseurl),
      cancelToken: cancelToken,
    ),
    gameId: gameId,
  );
}

@riverpod
GamePresenceRepository gamePresenceRepository(Ref ref, String gameId) {
  // The server pushes the presence snapshot to the subscribing session, so the
  // subscription has to be the authenticated one — an anonymous SUBSCRIBE is
  // never answered.
  final channel = ref.watch(
    authorizedStompChannelProvider('/topic/game/$gameId/presence'),
  );

  return GamePresenceRepositoryImpl(
    realtimeDataSource: GamePresenceRealtimeDataSource(channel),
  );
}

@riverpod
WatchGamePresenceUseCase watchGamePresenceUseCase(Ref ref, String gameId) {
  // watch (not read): the repo holds the presence STOMP subscription.
  return WatchGamePresenceUseCase(
    repository: ref.watch(gamePresenceRepositoryProvider(gameId)),
  );
}

/// Who is at the table, as the server sees it. Seeded with everyone present:
/// the server only speaks up when somebody drops.
@riverpod
Stream<GamePresence> gamePresenceFeed(Ref ref, String gameId) async* {
  yield GamePresence(gameId: gameId);

  yield* ref.watch(watchGamePresenceUseCaseProvider(gameId)).call();
}

@riverpod
FetchSpectatorsSnapshotUseCase fetchSpectatorsSnapshotUseCase(
  Ref ref,
  String gameId,
) {
  return FetchSpectatorsSnapshotUseCase(
    repository: ref.watch(spectatorsRepositoryProvider(gameId)),
  );
}

@riverpod
WatchSpectatorsUseCase watchSpectatorsUseCase(Ref ref, String gameId) {
  return WatchSpectatorsUseCase(
    repository: ref.watch(spectatorsRepositoryProvider(gameId)),
  );
}

@riverpod
class SpectatorsFeed extends _$SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) async* {
    final fetchSnapshot = ref.watch(
      fetchSpectatorsSnapshotUseCaseProvider(gameId),
    );

    final watchSpectators = ref.watch(watchSpectatorsUseCaseProvider(gameId));

    // REST snapshot first as the reliable initial state; live updates then
    // arrive over STOMP. Falls back to empty on transient errors.
    GameAudience snapshot;

    try {
      snapshot = await fetchSnapshot();
    } catch (_) {
      snapshot = const GameAudience();
    }

    yield snapshot;

    yield* watchSpectators();
  }
}

/// Filing a dispute over how a game was settled.
///
/// An authed write — the server reads the claimant from the token rather than
/// trusting a body — so it uses the token-carrying dio, like every other write
/// on this page.
@riverpod
FileDisputeUseCase fileDisputeUseCase(Ref ref) {
  final cancelToken = CancelToken();

  ref.onDispose(cancelToken.cancel);

  return FileDisputeUseCase(
    repository: DisputeRepositoryImpl(
      api: ComplaintApi(
        ref.read(authorizedDioProvider),
        baseUrl: AppConfig.baseurl,
      ),
    ),
  );
}
