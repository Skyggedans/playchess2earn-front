import 'dart:async';

import 'package:bishop/bishop.dart' as bishop;
import 'package:playchess2earn/src/core/analytics/analytics.dart';
import 'package:playchess2earn/src/core/analytics/providers/analytics.dart';
import 'package:playchess2earn/src/features/game/application/chess/anticipate_own_move_use_case.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:stream_transform/stream_transform.dart';

part 'game.g.dart';

typedef _GameStates = ({GameState? prev, GameState next});

@riverpod
class GameController extends _$GameController {
  GameCommandsUseCase get _commands =>
      ref.read(gameCommandsUseCaseProvider(gameId));

  /// The round the board is in, as the last frame named it. Every command
  /// names it, and the server refuses one for a round the board has left — a
  /// late copy from before a rematch. No frame yet: send none, unchecked.
  int? get _round => state.value?.currentRoundNumber;

  /// The offer standing, as the last frame named it. An accept or a decline
  /// names it, and the server refuses one naming another offer — a late copy
  /// of an answer to an offer since taken back and made again.
  String? get _offerId => state.value?.offerId;

  void abort() => _commands.abort(round: _round);

  void acceptDraw() => _commands.acceptDraw(offerId: _offerId, round: _round);

  /// Cancel the table while it is still waiting for an opponent. A waiting game
  /// is a lobby entry (no game session has started yet), so this routes through
  /// the lobby cancellation use case rather than the in-game cancel command.
  Future<void> cancelWaitingGame() =>
      ref.read(cancelWaitingGameUseCaseProvider)(gameId);

  void acceptRematch() {
    _commands.acceptRematch(offerId: _offerId, round: _round);
    ref.read(analyticsProvider).log(AnalyticsEvent.rematch(action: 'accept'));
  }

  /// Settles a win by abandonment now. The server would reach the same result
  /// on its own; this is the waiting player's way to stop waiting.
  Future<void> claimForfeit() => _commands.claimForfeit();

  void acceptRevertMove() =>
      _commands.acceptRevertMove(offerId: _offerId, round: _round);

  void declineDraw() => _commands.declineDraw(offerId: _offerId, round: _round);

  void declineRematch() =>
      _commands.declineRematch(offerId: _offerId, round: _round);

  void declineRevertMove() =>
      _commands.declineRevertMove(offerId: _offerId, round: _round);

  Future<void> move(
    String from,
    String to,
    String uci, {
    Piece? promotion,
  }) async {
    // The ply this move is: the plies the board holds, plus one. The server
    // refuses a move naming another ply, which is how a frame delivered twice,
    // or replayed from an earlier position that has become legal again, is
    // told from a move. Counted from the board's history, not `halfMoves` —
    // after enrichment that field is bishop's fifty-move clock, which a pawn
    // move or a capture resets to zero. No frame yet: send none, unchecked.
    final plies = state.value?.history.length;

    // On the board now, not a round trip from now (EG-798); counted first,
    // from the board before it.
    _anticipate(ownMoveAlgebraic(from, to, promotion: promotion));

    _commands.move(
      from,
      to,
      uci,
      promotion: promotion,
      number: plies == null ? null : plies + 1,
      round: _round,
    );
  }

  /// A crazyhouse drop of a [role] from the hand onto [square]; it names its
  /// ply and its round the way [move] does.
  Future<void> drop(PieceRole role, String square) async {
    final plies = state.value?.history.length;

    _anticipate(ownDropAlgebraic(role, square));

    _commands.drop(
      role,
      square,
      number: plies == null ? null : plies + 1,
      round: _round,
    );
  }

  void _anticipate(String algebraic) =>
      ref.read(gameStateFeedProvider(gameId).notifier).anticipate(algebraic);

  void offerDraw() => _commands.offerDraw(round: _round);

  void offerRematch() {
    _commands.offerRematch(round: _round);
    ref.read(analyticsProvider).log(AnalyticsEvent.rematch(action: 'offer'));
  }

  void offerRevertMove() => _commands.offerRevertMove(round: _round);

  void resign() => _commands.resign(round: _round);

  void addTime() => _commands.addTime(round: _round);

  @override
  Stream<GameState> build(String gameId) async* {
    final controller = StreamController<GameState>();

    ref.listen(gameStateFeedProvider(gameId), (prev, next) {
      if (next.hasValue) {
        controller.sink.add(next.requireValue);
      }
    });

    ref.onDispose(() => controller.close());

    yield* controller.stream;
  }
}

@riverpod
class GameHistoryController extends _$GameHistoryController {
  bishop.GameNavigator get bishopNavigator =>
      ref.read(bishopNavigatorProvider(gameId));

  Future<void> first() async {
    final bishopState = bishopNavigator.go(0, emit: false).gameState;

    state = await AsyncValue.guard(
      () async => await _recreateGameStateFromBishopState(bishopState),
    );
  }

  Future<void> go(int index) async {
    final bishopState = bishopNavigator.go(index, emit: false).gameState;

    state = await AsyncValue.guard(
      () async => await _recreateGameStateFromBishopState(bishopState),
    );
  }

  Future<void> last() async {
    final bishopState = bishopNavigator
        .go(bishopNavigator.mainLine.length, emit: false)
        .gameState;

    state = await AsyncValue.guard(
      () async => await _recreateGameStateFromBishopState(bishopState),
    );
  }

  Future<void> next() async {
    final bishopState = bishopNavigator.next(emit: false)?.gameState;

    if (bishopState != null) {
      state = await AsyncValue.guard(
        () async => await _recreateGameStateFromBishopState(bishopState),
      );
    }
  }

  Future<void> previous() async {
    final bishopState = bishopNavigator.previous(emit: false)?.gameState;

    if (bishopState != null) {
      state = await AsyncValue.guard(
        () async => await _recreateGameStateFromBishopState(bishopState),
      );
    }
  }

  Future<GameState> _recreateGameStateFromBishopState(
    bishop.BishopState bishopState,
  ) async {
    final gameState = await ref.read(gameStateFeedProvider(gameId).future);

    final bishopGame = await ref.read(
      bishopGameProvider(gameId, gameState.currentRoundNumber),
    );

    return ref
        .read(buildGameStateFromBishopStateUseCaseProvider)
        .call(
          base: gameState,
          bishopState: bishopState,
          bishopGame: bishopGame,
        );
  }

  @override
  Stream<GameState> build(String gameId) async* {
    ref.listen(bishopNavigatorProvider(gameId), (prev, next) async {
      if (prev?.index == (prev?.mainLine.length ?? 0) - 1) {
        state = await AsyncValue.guard(
          () async =>
              await _recreateGameStateFromBishopState(next.current.gameState),
        );
      }
    });
  }
}

@riverpod
class GameStateSwitcher extends _$GameStateSwitcher {
  @override
  Stream<GameState> build(String gameId) async* {
    final feedStreamController = StreamController<_GameStates>();
    final historyStreamController = StreamController<_GameStates?>();

    // fireImmediately: the board only renders once gameStateFeed already has a
    // value (game_page gates on it), so seed the switcher with the CURRENT
    // state. Without this, combineLatest below waits for a gameStateFeed
    // re-emission that never comes for a live, idle game — the board spins.
    ref.listen(gameStateFeedProvider(gameId), fireImmediately: true, (
      prev,
      next,
    ) {
      if (next.hasValue) {
        feedStreamController.sink.add((
          prev: prev?.value,
          next: next.requireValue,
        ));
      }
    });

    ref.listen(gameHistoryControllerProvider(gameId), (prev, next) {
      if (next.hasValue) {
        historyStreamController.sink.add((
          prev: prev?.value,
          next: next.requireValue,
        ));
      }
    });

    ref.onDispose(() {
      feedStreamController.close();
      historyStreamController.close();
    });

    yield* feedStreamController.stream.combineLatest(
      historyStreamController.stream.startWith(null),
      (feedGameStates, historyGameStates) {
        if (historyGameStates == null || feedGameStates.next.lastMove == null) {
          return feedGameStates.next;
        }

        if (feedGameStates.next.lastMove!.number ==
            historyGameStates.next.lastMove?.number) {
          return feedGameStates.next;
        }

        return historyGameStates.next;
      },
    );
  }
}
