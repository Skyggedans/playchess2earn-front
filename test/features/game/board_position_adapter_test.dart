import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';

void main() {
  group('positionStateAfterUci', () {
    // Ra8# — the back-rank mate the landing's bundled fallback uses.
    const backRank = '6k1/5ppp/8/8/8/8/8/R6K w - - 0 1';

    test('plays the move and carries it back as the last one', () {
      final after = positionStateAfterUci(backRank, 'a1a8');

      expect(after, isNotNull);

      // The rook has left a1 for a8 — the point being that the board shows the
      // position the solver produced, not the one they were given.
      expect(after!.fen, startsWith('R5k1/5ppp'));

      // Carried back so the board can highlight what was just found.
      expect(after.lastMove?.from, 'a1');
      expect(after.lastMove?.to, 'a8');
      expect(after.lastMove?.uci, 'a1a8');
    });

    test('the settled position is read-only', () {
      final after = positionStateAfterUci(backRank, 'a1a8');

      // Nobody is to move on a board that is only being looked at.
      expect(after!.isSpectator, isTrue);
    });

    test('an illegal move produces nothing rather than a wrong board', () {
      // There is no piece on d4, so this cannot be played.
      expect(positionStateAfterUci(backRank, 'd4d5'), isNull);
    });
  });
}
