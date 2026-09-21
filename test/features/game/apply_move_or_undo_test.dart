// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:bishop/bishop.dart' as bishop;
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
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
  test(
    'GR-FRAME-01: a frame that repeats the last move leaves the board alone',
    () {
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
    },
  );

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

  // The server writes moves the way scalachess does, bishop resolves them
  // its own way; what the SAN cannot say, the UCI can.
  group('a move the server wrote', () {
    bishop.Game crazyhouseAfterQxd5() {
      final game = bishop.Game(variant: bishop.CommonVariants.crazyhouse());

      for (final (index, san) in ['e4', 'd5', 'exd5', 'Qxd5'].indexed) {
        _apply.loadMove(game, Move(number: index + 1, san: san));
      }

      return game;
    }

    test('as a pawn drop with the piece letter is played', () {
      final game = crazyhouseAfterQxd5();

      _apply.loadMove(
        game,
        const Move(number: 5, to: 'e3', san: 'P@e3', uci: 'P@e3'),
      );

      expect(game.history.length, 6);
      expect(game.fen.split(' ').first.split('/')[5], '4P3');
    });

    test('as a drop by UCI alone is played', () {
      final game = crazyhouseAfterQxd5();

      _apply.loadMove(game, const Move(number: 5, to: 'e3', uci: 'P@e3'));

      expect(game.history.length, 6);
    });

    // bishop's atomic keeps the standard king: it may not step next to the
    // other king, and may not explode it while in check — lichess and the
    // server allow both. What the server played is on the board whatever
    // bishop makes of it; the server is the one that rules on legality.
    test('GR-FRAME-05: that bishop holds illegal is still played', () {
      final game = bishop.Game(
        variant: mapGameVariantToBishopVariant(.atomic),
        fen: '1r3b2/p2n2r1/2B2p2/2p4p/P4k2/1P5P/R2P1K2/5Q2 w - - 5 29',
      );

      expect(game.getMoveSan('Kg3'), isNull);

      _apply.loadMove(
        game,
        const Move(number: 57, from: 'f2', to: 'g3', san: 'Kg3', uci: 'f2g3'),
      );

      expect(game.history.length, 2);
      expect(
        game.fen,
        startsWith('1r3b2/p2n2r1/2B2p2/2p4p/P4k2/1P4KP/R2P4/5Q2 b'),
      );
    });

    test('with a disambiguation bishop does not expect is played by UCI', () {
      final game = bishop.Game(variant: bishop.Variant.standard());

      _apply.loadMove(
        game,
        const Move(number: 1, from: 'g1', to: 'f3', san: 'Ngf3', uci: 'g1f3'),
      );

      expect(game.moveHistorySan, ['Nf3']);
    });
  });

  // A Chess960 back rank is drawn by the server; the client's board built
  // from the variant alone starts from a rank of its own, and every move of
  // the round would then be played on the wrong board.
  group('a round-start frame', () {
    const startFen = 'bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w KQkq - 0 1';

    GameState roundStart({
      String? fen = startFen,
      List<Move> moves = const [],
    }) => GameState(
      id: 'g1',
      receivedAt: DateTime(2026, 9, 17, 19, 30),
      status: .started,
      moves: moves,
      fen: fen,
    );

    test('seeds a fresh board with its position', () {
      final game = bishop.Game(variant: bishop.CommonVariants.chess960());

      _apply.seed(game, roundStart());

      expect(
        game.fen,
        startsWith('bbqnnrkr/pppppppp/8/8/8/8/PPPPPPPP/BBQNNRKR w'),
      );
      expect(game.history.length, 1);
      expect(game.getMoveSan('O-O'), isNull);
      expect(game.getMove('g1g2'), isNull);
      expect(game.generateLegalMoves(), isNotEmpty);
    });

    test('GR-FRAME-07: leaves a board that already holds a move alone', () {
      final game = _afterBf3();
      final fen = game.fen;

      _apply.seed(game, roundStart());

      expect(game.fen, fen);
    });

    test('is not a mid-round snapshot', () {
      final game = bishop.Game(variant: bishop.Variant.standard());
      final fen = game.fen;

      _apply.seed(
        game,
        roundStart(
          fen: 'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2',
          moves: const [_bf3],
        ),
      );

      expect(game.fen, fen);
    });
  });
}
