import 'package:dartchess/dartchess.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/domain/engine_line.dart';

const _afterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';

/// 1. e3 b5: in antichess White must take, so only Bxb5 is legal.
const _antichessTake =
    'rnbqkbnr/p1pppppp/8/1p6/8/4P3/PPPP1PPP/RNBQKBNR w - - 0 2';

const _line = ['e7e5', 'g1f3', 'b8c6'];

Move _move(String uci) => Move.parse(uci)!;

/// The engine's line, stepped through on the analysis board (EG-796).
void main() {
  group('the board before the move', () {
    test('is the position it was played from, with the best move and the '
        'played one to draw', () {
      final board = variationBoardOf(
        fenBefore: _afterE4,
        line: _line,
        step: 0,
        played: 'f7f6',
      );

      expect(board?.fen, _afterE4);
      expect(board?.shown, _move('e7e5'));
      expect(board?.played, _move('f7f6'));
    });

    test('draws no played move the position does not allow', () {
      final board = variationBoardOf(
        fenBefore: _afterE4,
        line: _line,
        step: 0,
        played: 'e2e4',
      );

      expect(board?.shown, _move('e7e5'));
      expect(board?.played, isNull);
    });
  });

  group('a step into the line', () {
    test('is the position after that many of its moves, the last drawn', () {
      final board = variationBoardOf(fenBefore: _afterE4, line: _line, step: 2);

      expect(
        board?.fen,
        'rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 1 2',
      );
      expect(board?.shown, _move('g1f3'));
      expect(board?.played, isNull);
    });

    test('past the end of the line, or past a move that does not read, is '
        'not shown', () {
      expect(
        variationBoardOf(fenBefore: _afterE4, line: _line, step: 4),
        isNull,
      );
      expect(
        variationBoardOf(
          fenBefore: _afterE4,
          line: const ['e7e5', 'e7e5'],
          step: 2,
        ),
        isNull,
      );
      expect(
        variationBoardOf(fenBefore: 'not a fen', line: _line, step: 1),
        isNull,
      );
    });

    test('drops a piece in crazyhouse', () {
      final board = variationBoardOf(
        fenBefore:
            'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR[Nn] w KQkq - 0 1',
        line: const ['N@e4'],
        step: 1,
        variant: .crazyHouse,
      );

      expect(board?.shown, const DropMove(to: Square.e4, role: Role.knight));
      expect(board?.fen, startsWith('rnbqkbnr/pppppppp/8/8/4N3/8/'));
    });
  });

  group("the game's variant", () {
    test('rules the line: antichess forces the capture chess would not', () {
      expect(
        variationBoardOf(
          fenBefore: _antichessTake,
          line: const ['g1f3'],
          step: 1,
          variant: .antiChess,
        ),
        isNull,
      );
      expect(
        variationBoardOf(
          fenBefore: _antichessTake,
          line: const ['g1f3'],
          step: 1,
          variant: .classic,
        )?.shown,
        _move('g1f3'),
      );
      expect(lineMovesOf(_antichessTake, const ['f1b5'], variant: .antiChess), [
        '2. Bxb5',
      ]);
    });
  });

  test('a line reads one label per move, numbered as the line is', () {
    expect(lineMovesOf(_afterE4, _line), ['1… e5', '2. Nf3', 'Nc6']);
    expect(numberedLineOf(_afterE4, _line), '1… e5 2. Nf3 Nc6');
  });
}
