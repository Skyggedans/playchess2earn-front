import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/board_moves.dart';

void main() {
  // A drop has no square it came from; read as two squares, `P@e3` became a
  // move from "P@" — which the board could not parse, live or post-game.
  test('a drop is highlighted on the square it landed on', () {
    expect(
      boardMoveOf(to: 'e3', uci: 'P@e3'),
      const dc.DropMove(to: dc.Square.e3, role: .pawn),
    );
    expect(
      boardMoveOf(uci: 'N@f7'),
      const dc.DropMove(to: dc.Square.f7, role: .knight),
    );
  });

  test('a move by its two squares, or by its UCI alone', () {
    expect(
      boardMoveOf(from: 'e2', to: 'e4', uci: 'e2e4'),
      const dc.NormalMove(from: dc.Square.e2, to: dc.Square.e4),
    );
    expect(
      boardMoveOf(uci: 'd7c8q'),
      const dc.NormalMove(from: dc.Square.d7, to: dc.Square.c8),
    );
  });

  test('a move that says too little highlights nothing', () {
    expect(boardMoveOf(to: 'e4'), isNull);
    expect(boardMoveOf(uci: 'P@'), isNull);
    expect(boardMoveOf(), isNull);
  });
}
