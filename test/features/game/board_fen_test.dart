import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/application/chess/board_fen.dart';

/// The server's FEN is scalachess's and the client's is bishop's; only the
/// ranks and the side to move are theirs to agree on.
void main() {
  test('the ranks and the side to move are what is compared', () {
    expect(
      boardOf('rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1'),
      'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b',
    );
  });

  test('castling rights, en passant and the counters are not', () {
    // scalachess writes the en-passant square only when a capture is on,
    // bishop always; Chess960 rights come as X-FEN from one and Shredder
    // from the other.
    expect(
      boardOf('rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq e3 0 1'),
      boardOf('rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b HAha - 0 1'),
    );
  });

  test('the side to move is', () {
    expect(
      boardOf('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1'),
      isNot(
        boardOf('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR b KQkq - 0 1'),
      ),
    );
  });

  test('a crazyhouse pocket is dropped whichever way it is written', () {
    // scalachess: a ninth segment; bishop: brackets inside the eighth rank;
    // both may mark a promoted piece with `~`.
    expect(
      boardOf('rnbqkbnr/pppp1ppp/8/4p3/8/8/PPPP1PPP/RNBQ~KBNR/Pp w KQkq - 0 3'),
      boardOf('rnbqkbnr/pppp1ppp/8/4p3/8/8/PPPP1PPP/RNBQKBNR[Pp] w KQkq - 0 3'),
    );
  });

  test('a three-check tally after the counters changes nothing', () {
    expect(
      boardOf('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1 +0+0'),
      boardOf('rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1'),
    );
  });
}
