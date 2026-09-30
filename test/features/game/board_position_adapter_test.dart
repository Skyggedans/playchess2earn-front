import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';

void main() {
  group('positionStateFromFen', () {
    // An arena's board previews draw the server's FEN; a crazyhouse board's
    // carries both hands after the eighth rank, and the preview threw on it.
    test('draws a crazyhouse position, its hands left off the board', () {
      final state = positionStateFromFen(
        'rnb1kbnr/ppp1pppp/8/3q4/8/4P3/PPPP1PPP/RNBQKBNR/p b KQkq - 0 3',
      );

      expect(
        state.fen,
        startsWith('rnb1kbnr/ppp1pppp/8/3q4/8/4P3/PPPP1PPP/RNBQKBNR b'),
      );
    });
  });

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
