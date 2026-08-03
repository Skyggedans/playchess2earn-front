import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';

void main() {
  test('a standalone position computes the legal moves the board needs', () {
    // RawBoard reads GameState.legalMoves and does not compute them — a live
    // game gets them from the server, and a puzzle has nobody to ask.
    final state = positionStateFromFen('6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1');

    expect(state.legalMoves['a1'], contains('a8'));
    expect(state.legalMoves['a1'], isNot(contains('b3')));
  });

  test('the side to move drives orientation and who may move', () {
    final white = positionStateFromFen('6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1');
    final black = positionStateFromFen('6k1/5ppp/8/8/8/8/8/R5K1 b - - 0 1');

    expect(white.ownSide, GameSide.white);
    expect(white.currentSide, GameSide.white);
    expect(black.ownSide, GameSide.black);
  });

  test('the position presents as in progress so the board stays playable', () {
    // Every terminal status makes RawBoard read-only, which would freeze a
    // perfectly solvable puzzle.
    final state = positionStateFromFen('6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1');

    expect(state.status, GameStatus.inProgress);
    expect(state.isSpectator, isFalse);
  });

  test('the position carries no id, so the board draws no debug label', () {
    // RawBoard unconditionally paints gameState.id in the corner.
    expect(
      positionStateFromFen('6k1/5ppp/8/8/8/8/8/R5K1 w - - 0 1').id,
      isNull,
    );
  });

  test('a position in check reports it so the king square is highlighted', () {
    final state = positionStateFromFen('6k1/5ppp/8/8/8/8/8/6KR b - - 0 1');

    expect(state.inCheck, isFalse);

    final checked = positionStateFromFen('R5k1/5ppp/8/8/8/8/8/6K1 b - - 0 1');

    expect(checked.inCheck, isTrue);
  });

  test('a promotion is offered as a legal destination', () {
    final state = positionStateFromFen('8/P5k1/8/8/8/8/6K1/8 w - - 0 1');

    expect(state.legalMoves['a7'], contains('a8'));
  });
}
