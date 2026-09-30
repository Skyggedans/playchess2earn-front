// The codes a refused command comes back with. A build that does not know a
// code shrugs (`unknown`). The move guards' names let the client tell a move
// for the other side, or for another ply, from a move the board simply would
// not allow; the stake refusals' names let it say whose stake a staked rematch
// could not put up.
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

  test('a stake of my own that cannot be put up has a name', () {
    expect(
      StompErrorCode.fromCode('STAKE_REFUSED'),
      StompErrorCode.stakeRefused,
    );
  });

  test("the opponent's stake that cannot be put up has a name", () {
    expect(
      StompErrorCode.fromCode('OPPONENT_STAKE_REFUSED'),
      StompErrorCode.opponentStakeRefused,
    );
  });

  test('giving time with no clock to credit has a name', () {
    expect(
      StompErrorCode.fromCode('UNABLE_TO_ADD_TIME'),
      StompErrorCode.unableToAddTime,
    );
  });
}
