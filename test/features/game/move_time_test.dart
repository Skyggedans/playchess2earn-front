import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/presentation/move_time.dart';

/// The time a move took, as the history shows it beside the move (EG-732).
void main() {
  const history = [
    Move(number: 1, san: 'e4', playedAtMs: 10000),
    Move(number: 2, san: 'e5', playedAtMs: 10400),
    Move(number: 3, san: 'Nf3', playedAtMs: 17400),
    Move(number: 4, san: 'Nc6'),
    Move(number: 5, san: 'Bb5', playedAtMs: 83000),
  ];

  test('a move took the time since the ply before it', () {
    expect(moveTimeOf(history, 1), const Duration(milliseconds: 400));
    expect(moveTimeOf(history, 2), const Duration(seconds: 7));
  });

  test('the first ply has nothing to be measured from', () {
    expect(moveTimeOf(history, 0), isNull);
  });

  test('a ply with a stamp missing on either side shows no time', () {
    expect(moveTimeOf(history, 3), isNull);
    expect(moveTimeOf(history, 4), isNull);
  });

  test('a time is written short: tenths, seconds, then minutes', () {
    expect(formatMoveTime(const Duration(milliseconds: 400)), '0.4s');
    expect(formatMoveTime(const Duration(seconds: 7)), '7s');
    expect(formatMoveTime(const Duration(seconds: 65)), '1:05');
  });

  test('a piece move names its piece, a pawn move and castling do not', () {
    expect(sanPieceLetter('Nf3'), 'N');
    expect(sanPieceLetter('Qxe5+'), 'Q');
    expect(sanPieceLetter('e4'), isNull);
    expect(sanPieceLetter('O-O'), isNull);
  });
}
