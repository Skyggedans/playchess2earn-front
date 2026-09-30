import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/application/chess/final_position.dart';

void main() {
  // The analysis banner reads the round's last position to tell a mate from a
  // stalemate. Read by standard rules, a crazyhouse side boxed in with a
  // piece in hand is stalemated — and a won game was headlined as a draw.
  test('a crazyhouse side with a drop to play is not stalemated', () {
    const fen = 'k7/8/1Q6/8/8/8/8/7K/p b - - 0 1';

    expect(finalPositionOf(fen, .crazyHouse).isStalemate, isFalse);
    expect(finalPositionOf(fen, .crazyHouse).isCheckmate, isFalse);
  });

  test('a mate by drop is a checkmate', () {
    const fen = '4R1k1/5ppp/8/8/8/8/5PPP/6K1/ b - - 1 1';

    expect(finalPositionOf(fen, .crazyHouse).isCheckmate, isTrue);
  });

  test('a classic stalemate is still one', () {
    const fen = 'k7/8/1Q6/8/8/8/8/7K b - - 0 1';

    expect(finalPositionOf(fen, .classic).isStalemate, isTrue);
  });

  test('no position, or one that does not read, is neither', () {
    expect(finalPositionOf(null, .classic).isCheckmate, isFalse);
    expect(finalPositionOf('not a fen', .classic).isStalemate, isFalse);
  });
}
