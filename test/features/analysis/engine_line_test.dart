import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/analysis/domain/engine_line.dart';

const _start = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';
const _afterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';

/// The engine's moves read the way a player reads them (EG-773).
void main() {
  group('a best move', () {
    test('reads as SAN from the position it was found in', () {
      expect(sanOf(_afterE4, 'e7e5'), 'e5');
      expect(sanOf(_afterE4, 'g8f6'), 'Nf6');
    });

    test('castles as O-O', () {
      const fen =
          'r1bqk1nr/pppp1ppp/2n5/2b1p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 4 4';

      expect(sanOf(fen, 'e1g1'), 'O-O');
    });

    test('marks a mate', () {
      const fen =
          'rnbqkbnr/ppppp2p/5p2/6p1/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 3';

      expect(sanOf(fen, 'd1h5'), 'Qh5#');
    });

    test('drops a piece in crazyhouse', () {
      const fen =
          'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR[Nn] w KQkq - 0 1';

      expect(sanOf(fen, 'N@e4'), 'N@e4');
    });

    test('is not guessed at when the position does not allow it', () {
      expect(sanOf(_afterE4, 'e2e4'), isNull);
      expect(sanOf('not a fen', 'e2e4'), isNull);
      expect(sanOf(_afterE4, 'zz'), isNull);
    });
  });

  group('a line', () {
    test('from Black to move opens on the move number with an ellipsis', () {
      expect(
        numberedLineOf(_afterE4, ['e7e5', 'g1f3', 'b8c6']),
        '1… e5 2. Nf3 Nc6',
      );
    });

    test('from White to move numbers every White move', () {
      expect(
        numberedLineOf(_start, ['e2e4', 'e7e5', 'g1f3']),
        '1. e4 e5 2. Nf3',
      );
    });

    test('stops before the first move that does not read', () {
      expect(numberedLineOf(_start, ['e2e4', 'e2e4', 'g1f3']), '1. e4');
    });

    test('is nothing when not even its first move reads', () {
      expect(numberedLineOf(_start, ['e7e5']), isNull);
      expect(numberedLineOf(_start, const []), isNull);
    });
  });
}
