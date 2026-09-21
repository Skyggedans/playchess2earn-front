// The codes a refused move comes back with. A build that does not know a
// code shrugs (`unknown`); these two are the move guards' names, so the
// client can tell a move for the other side, or for another ply, from a
// move the board simply would not allow.
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/errors/stomp_error_code.dart';

void main() {
  test('a move for the other side has a name', () {
    expect(
      StompErrorCode.fromCode('NOT_YOUR_TURN'),
      StompErrorCode.notYourTurn,
    );
  });

  test('a move for another ply has a name', () {
    expect(
      StompErrorCode.fromCode('MOVE_OUT_OF_ORDER'),
      StompErrorCode.moveOutOfOrder,
    );
  });
}
