import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

const _apply = ApplyMoveOrUndoToBishopUseCase();

/// Round 2 of prod game 9je9uqI5 up to 17.Bf3 — the position in which black's
/// reply `Qxf3+` is also a legal move for white (`Qd1xf3`).
const _plies = [
  'e4', 'd5', 'exd5', 'Qxd5', 'f4', 'Bf5', 'Be2', 'Nf6', 'g3', 'Ne4', //
  'd3', 'Qa5+', 'Kf1', 'Nxg3+', 'Kg2', 'Qd5+', 'Bf3',
];

const _bf3 = Move(number: 17, from: 'e2', to: 'f3', san: 'Bf3', uci: 'e2f3');

const _qxf3 = Move(number: 18, from: 'd5', to: 'f3', san: 'Qxf3+', uci: 'd5f3');

GameState _frame({required Move lastMove, GameStatus status = .inProgress}) =>
    GameState(
      id: 'g1',
      receivedAt: DateTime(2026, 9, 16, 17, 38),
      status: status,
      lastMove: lastMove,
    );

bishop.Game _afterBf3() {
  final game = bishop.Game(variant: bishop.Variant.standard());

  for (final (index, san) in _plies.indexed) {
    _apply.loadMove(game, Move(number: index + 1, san: san));
  }

  return game;
}

void main() {
  test('a new move is played', () {
    final game = _afterBf3();

    _apply(
      bishopGame: game,
      incoming: _frame(lastMove: _qxf3),
      previous: _frame(lastMove: _bf3),
    );

    expect(game.moveHistorySan.length, 18);
    expect(game.moveHistorySan.last, 'Qxf3+');
    expect(game.fen, startsWith('rn2kb1r/ppp1pppp/8/5b2/5P2/3P1qn1/PPP3KP/'));
  });

  // The evaluation frame that follows every move, the terminal frame, a rematch
  // offer and the snapshot sent on each SUBSCRIBE all repeat the last move.
  // Bishop resolves a SAN against the side to move, so when the same SAN is
  // legal for the other side too the repeat played a phantom move: after
  // 18…Qxf3+ the board gained 19.Qxf3, white had no legal move left and lost
  // on time.
  test('a frame that repeats the last move leaves the board alone', () {
    final game = _afterBf3();

    _apply(
      bishopGame: game,
      incoming: _frame(lastMove: _qxf3),
      previous: _frame(lastMove: _bf3),
    );

    final fen = game.fen;

    _apply(
      bishopGame: game,
      incoming: _frame(lastMove: _qxf3),
      previous: _frame(lastMove: _qxf3),
    );

    expect(game.moveHistorySan.length, 18);
    expect(game.fen, fen);
  });

  test('the terminal frame repeating the last move leaves the board alone', () {
    final game = _afterBf3();

    _apply(
      bishopGame: game,
      incoming: _frame(lastMove: _qxf3),
      previous: _frame(lastMove: _bf3),
    );

    _apply(
      bishopGame: game,
      incoming: _frame(lastMove: _qxf3, status: .timedOut),
      previous: _frame(lastMove: _qxf3),
    );

    expect(game.moveHistorySan.length, 18);
    expect(game.moveHistorySan.last, 'Qxf3+');
  });
}
