import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/application/chess/material_advantage.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

const _start = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

void main() {
  test('nobody is ahead at the start', () {
    expect(materialAdvantageOf(fen: _start, variant: .classic), isNull);
  });

  test('white a queen up is +9 for white', () {
    expect(
      materialAdvantageOf(
        fen: 'rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        variant: .classic,
      ),
      (side: GameSide.white, points: 9),
    );
  });

  test('black a rook and a knight up is +8 for black', () {
    expect(
      materialAdvantageOf(
        fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/1NBQKB1R w Kkq - 0 1',
        variant: .classic,
      ),
      (side: GameSide.black, points: 8),
    );
  });

  test('a promoted pawn counts as the piece it became', () {
    // White has a second queen instead of a pawn: 9 - 1 = 8.
    expect(
      materialAdvantageOf(
        fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPQ/RNBQKBNR w KQkq - 0 1',
        variant: .classic,
      ),
      (side: GameSide.white, points: 8),
    );
  });

  test('a Chess960 start is level too', () {
    expect(
      materialAdvantageOf(
        fen: 'nrbbqkrn/pppppppp/8/8/8/8/PPPPPPPP/NRBBQKRN w GBgb - 0 1',
        variant: .chess960,
      ),
      isNull,
    );
  });

  test('crazyhouse has no advantage to show: captures come back', () {
    expect(
      materialAdvantageOf(
        fen: 'rnb1kbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR[Q] w KQkq - 0 1',
        variant: .crazyHouse,
      ),
      isNull,
    );
  });

  test('horde starts lopsided by design, so it shows nothing', () {
    expect(
      materialAdvantageOf(
        fen:
            'rnbqkbnr/pppppppp/8/1PP2PP1/PPPPPPPP/PPPPPPPP/PPPPPPPP/PPPPPPPP w kq - 0 1',
        variant: .horde,
      ),
      isNull,
    );
  });

  test('a malformed position shows nothing rather than throwing', () {
    expect(materialAdvantageOf(fen: 'not a fen', variant: .classic), isNull);
  });
}
