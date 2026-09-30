// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:bishop/bishop.dart' as bishop;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/game/application/chess/apply_move_or_undo_to_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/bishop_mappers.dart';
import 'package:playchess2earn/src/features/game/application/chess/build_game_state_from_bishop_state_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/enrich_game_state_from_bishop_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_history_to_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_drops_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/map_bishop_legal_moves_use_case.dart';
import 'package:playchess2earn/src/features/game/application/chess/pockets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

const _apply = ApplyMoveOrUndoToBishopUseCase();

/// Crazyhouse after 1.e4 d5 2.exd5 Qxd5: a pawn in each hand.
bishop.Game _afterQxd5() {
  final game = bishop.Game(variant: mapGameVariantToBishopVariant(.crazyHouse));

  for (final (index, san) in ['e4', 'd5', 'exd5', 'Qxd5'].indexed) {
    _apply.loadMove(game, Move(number: index + 1, san: san));
  }

  return game;
}

void main() {
  // The legal-move map is keyed by the square a piece moves from, which a
  // drop has none of; bishop writes a drop as `p@e3`, and cutting it like a
  // square gave the board a `p@` origin.
  test('the legal-move map holds squares only', () {
    final legalMoves = const MapBishopLegalMovesUseCase()(_afterQxd5());

    expect(legalMoves.keys, everyElement(matches(RegExp(r'^[a-h][1-8]$'))));
    expect(legalMoves['d2'], contains('d3'));
    expect(legalMoves.values, everyElement(isNotEmpty));
  });

  // Lichess lets a pawn dropped on its second rank open with two squares;
  // bishop's standard rule ties the double step to a piece that has never
  // moved, which a dropped one is not.
  test('a pawn dropped on its second rank may move two squares', () {
    final game = _afterQxd5();

    _apply.loadMove(game, const Move(number: 5, to: 'e2', san: 'P@e2'));
    _apply.loadMove(game, const Move(number: 6, san: 'Nf6'));

    expect(game.history.length, 7);
    expect(game.getMoveSan('e4'), isNotNull);
  });

  test('a dropped piece comes from nowhere in the history', () {
    final game = _afterQxd5();

    _apply.loadMove(game, const Move(number: 5, to: 'e3', san: 'P@e3'));

    final history = const MapBishopHistoryToMovesUseCase()(game);

    expect(history.last.from, isNull);
    expect(history.last.to, 'e3');
    expect(history.last.number, 5);
  });

  // bishop writes a pawn drop `@e3` and every drop's UCI in lower case; the
  // server, lichess and the move list say `P@e3`, whichever side dropped.
  test('a drop reads in the history the way the server writes it', () {
    final game = _afterQxd5();

    _apply.loadMove(game, const Move(number: 5, to: 'e3', san: 'P@e3'));
    _apply.loadMove(game, const Move(number: 6, to: 'e4', san: 'P@e4'));

    final history = const MapBishopHistoryToMovesUseCase()(game);

    expect(history.map((m) => m.san).skip(4), ['P@e3', 'P@e4']);
    expect(history.map((m) => m.uci).skip(4), ['P@e3', 'P@e4']);
  });

  // Stepping back to a drop rebuilt its last move from bishop's origin
  // square — the hand, which has no name — and the board choked on it.
  test(
    'a position replayed from the history names its drop, not an origin',
    () {
      final game = _afterQxd5();

      _apply.loadMove(game, const Move(number: 5, to: 'e3', san: 'P@e3'));

      final state = const BuildGameStateFromBishopStateUseCase()(
        base: GameState(receivedAt: DateTime(2026, 9, 30)),
        bishopState: game.history.last,
        bishopGame: game,
      );

      expect(state.lastMove?.from, isNull);
      expect(state.lastMove?.to, 'e3');
      expect(state.lastMove?.uci, 'P@e3');
    },
  );

  group('crazyhouse hands', () {
    test(
      "GR-DROP-05: a capture puts the piece in the capturer's hand, and a promoted one goes back as a pawn",
      () {
        // 3.P@d7+ Kd8 4.dxc8=Q+ Kxc8: the dropped pawn takes the bishop and
        // becomes a queen, and the queen goes to black's hand as a pawn.
        final game = _afterQxd5();

        for (final (index, san) in [
          'P@d7+',
          'Kd8',
          'dxc8=Q+',
          'Kxc8',
        ].indexed) {
          _apply.loadMove(game, Move(number: index + 5, san: san));
        }

        expect(game.history.length, 9);
        expect(
          pocketsOfBishop(game),
          {Piece.whiteBishop: 1, Piece.blackPawn: 2}.lock,
        );
      },
    );

    test('are carried on the state, with the drops the side to move has', () {
      final state =
          EnrichGameStateFromBishopUseCase(
            mapHistoryToMoves: const MapBishopHistoryToMovesUseCase(),
            mapLegalMoves: const MapBishopLegalMovesUseCase(),
            mapLegalDrops: const MapBishopLegalDropsUseCase(),
          )(
            state: GameState(receivedAt: DateTime(2026, 9, 30)),
            bishopGame: _afterQxd5(),
          );

      expect(state.pockets, {Piece.whitePawn: 1, Piece.blackPawn: 1}.lock);
      expect(state.legalDrops.keys, [PieceRole.pawn]);
      expect(state.legalDrops[PieceRole.pawn], contains('e3'));
    });

    test('a position from the history shows the hands it had then', () {
      final game = _afterQxd5();

      final state = const BuildGameStateFromBishopStateUseCase()(
        base: GameState(receivedAt: DateTime(2026, 9, 30)),
        bishopState: game.history[3],
        bishopGame: game,
      );

      expect(state.pockets, {Piece.whitePawn: 1}.lock);
    });
  });

  group('legal drops', () {
    test(
      'GR-DROP-02: the board offers a drop only where the rules allow one',
      () {
        // After 2…Qxd5 white holds a pawn: every empty square but the eighth
        // rank's — d8 is empty now — and none that holds a piece.
        final drops = const MapBishopLegalDropsUseCase()(_afterQxd5());

        expect(drops.keys, [PieceRole.pawn]);
        expect(drops[PieceRole.pawn], containsAll(['e3', 'e4', 'd7', 'a6']));
        expect(drops[PieceRole.pawn], isNot(contains('d8')));
        expect(drops[PieceRole.pawn], isNot(contains('d2')));

        // Black in check on the e-file, a knight in hand: only the squares
        // that block the check.
        final inCheck = bishop.Game(
          variant: mapGameVariantToBishopVariant(.crazyHouse),
          fen: '4k3/8/8/8/8/8/8/4R1K1[n] b - - 0 1',
        );

        expect(
          const MapBishopLegalDropsUseCase()(inCheck)[PieceRole.knight],
          {'e2', 'e3', 'e4', 'e5', 'e6', 'e7'}.lock,
        );

        // A pawn is never offered the first rank either.
        final pawnInHand = bishop.Game(
          variant: mapGameVariantToBishopVariant(.crazyHouse),
          fen: 'k7/8/8/8/8/8/8/6K1[P] w - - 0 1',
        );

        final pawnSquares = const MapBishopLegalDropsUseCase()(
          pawnInHand,
        )[PieceRole.pawn]!;

        expect(pawnSquares, contains('a2'));
        expect(
          pawnSquares.where((s) => s.endsWith('1') || s.endsWith('8')),
          isEmpty,
        );
      },
    );
  });

  // bishop counts what is missing against the variant's start position and
  // trips over a piece the start position never had — a promoted queen in
  // horde — and over a finished game's state; the feed died with it.
  group('captured pieces', () {
    test('are counted against the game\'s own start position', () {
      final game = bishop.Game(
        variant: mapGameVariantToBishopVariant(.classic),
      );

      for (final (index, san) in ['e4', 'd5', 'exd5', 'Qxd5'].indexed) {
        _apply.loadMove(game, Move(number: index + 1, san: san));
      }

      final captured = getCapturedPiecesFromBishop(game);

      expect(captured[.whitePawn], 1);
      expect(captured[.blackPawn], 1);
      expect(captured.containsKey(.whiteQueen), isFalse);
    });

    test('survive a promotion the start position never had', () {
      final game = bishop.Game(
        variant: mapGameVariantToBishopVariant(.horde),
        fen: '4k3/1P6/8/8/8/8/8/8 w - - 0 1',
      );

      _apply.loadMove(game, const Move(number: 1, san: 'b8=Q+'));

      // The pawn left the board; the queen it became is not a missing one.
      expect(getCapturedPiecesFromBishop(game), {Piece.whitePawn: 1}.lock);
    });

    test('are counted for a game that has ended', () {
      final game = bishop.Game(
        variant: mapGameVariantToBishopVariant(.classic),
      );

      for (final (index, san) in ['f3', 'e5', 'g4', 'Qh4#'].indexed) {
        _apply.loadMove(game, Move(number: index + 1, san: san));
      }

      expect(game.gameOver, isTrue);
      expect(getCapturedPiecesFromBishop(game), isEmpty);
    });
  });

  // bishop's atomic keeps the standard king's idea of check; lichess and the
  // server play it differently, and the board must offer what the server
  // accepts and nothing it refuses.
  group('atomic legal moves', () {
    IMap<String, ISet<String>> legalMovesAt(String fen) =>
        const MapBishopLegalMovesUseCase()(
          bishop.Game(
            variant: mapGameVariantToBishopVariant(.atomic),
            fen: fen,
          ),
        );

    test('a king may step next to the other king', () {
      final moves = legalMovesAt(
        '1r3b2/p2n2r1/2B2p2/2p4p/P4k2/1P5P/R2P1K2/5Q2 w - - 5 29',
      );

      expect(moves['f2'], containsAll(['g3', 'f3']));
    });

    test('a capture that explodes the other king is offered out of check', () {
      final moves = legalMovesAt(
        '2qk1bnr/pp1Qpppp/3p4/2p5/1PP3b1/P4P2/3PPKPP/RNB2BNR b - - 1 7',
      );

      expect(moves['g4'], contains('f3'));
      expect(moves['g4'], isNot(contains('h3')));
    });

    test('a capture next to its own king is not offered', () {
      final moves = legalMovesAt('k7/8/8/8/8/8/Q2n4/4K3 w - - 0 1');

      expect(moves['a2'], isNot(contains('d2')));
      expect(moves['a2'], contains('a1'));
      expect(moves['e1'], isNot(contains('d2')));
      expect(moves['e1'], contains('d1'));
    });

    test('a king never captures', () {
      final moves = legalMovesAt('k7/8/8/8/8/8/4p3/4K3 w - - 0 1');

      expect(moves['e1'], isNot(contains('e2')));
      expect(moves['e1'], contains('d2'));
    });
  });

  // Three rules bishop gets wrong that the random games turned up, each
  // once in a few hundred games; the server refuses all three.
  group('moves bishop offers and the server refuses', () {
    IMap<String, ISet<String>> legalMovesAt(GameVariant variant, String fen) =>
        const MapBishopLegalMovesUseCase()(
          bishop.Game(
            variant: mapGameVariantToBishopVariant(variant),
            fen: fen,
          ),
        );

    test('castling with a rook that was blown up', () {
      // White's Rxh7 exploded the rook on h8; bishop kept the right.
      final moves = legalMovesAt(
        .atomic,
        'rnbqk3/pppp1p2/4p2b/2P5/6P1/8/PP1PPP2/RNBQKBN1 b Qkq - 0 6',
      );

      expect(moves['e8'], isNot(contains('g8')));
      expect(moves['e8'], containsAll(['e7', 'f8']));

      // The queen where the rook stood is no rook.
      final withQueen = legalMovesAt(
        .atomic,
        'q3k3/2p2p1r/4p2n/2PP3p/5PPP/1P1B1R1b/3RK3/8 b q - 0 28',
      );

      expect(withQueen['e8'], isNot(contains('c8')));
    });

    test('castling through a square the other side attacks, in Chess960', () {
      // The queen on f6 covers d8, which the king would cross.
      final moves = legalMovesAt(
        .chess960,
        'q2rkbrn/p1p2p2/2nppQp1/7p/P1P1PPP1/1PpPB3/5K1P/3b1BRN b kq - 0 13',
      );

      expect(moves['e8'], isNot(contains('d8')));
      expect(moves['e8'], contains('d7'));
    });

    test('taking en passant a pawn that came from its first rank', () {
      // Horde lets a pawn leave the first rank with two squares; that gives
      // no en passant, on lichess or the server.
      final moves = legalMovesAt(
        .horde,
        'b7/3p4/1P1k3r/p4P1P/4P1P1/PPPP1PPp/2PPPP1P/PPP1PP1P b - g2 0 35',
      );

      expect(moves['h3'] ?? const ISet<String>.empty(), isNot(contains('g2')));
    });
  });
}
