import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// One captured invocation of the board's `onMove` callback.
typedef _Move = ({String from, String to, String uci, Piece? promotion});

typedef _OnMove =
    void Function(String from, String to, String uci, {Piece? promotion});

/// A callback that records every move the board emits, plus the backing list.
({List<_Move> moves, _OnMove onMove}) _recorder() {
  final moves = <_Move>[];

  void record(String from, String to, String uci, {Piece? promotion}) {
    moves.add((from: from, to: to, uci: uci, promotion: promotion));
  }

  return (moves: moves, onMove: record);
}

/// Board start position, black (the opponent) to move — so a move we make lands
/// as a premove instead of being sent.
final _opponentToMove = GameState(
  receivedAt: DateTime(2026),
  id: 'g1',
  status: .inProgress,
  ownSide: .white,
  currentSide: .black,
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR b KQkq - 0 1',
);

/// A second still-opponent-to-move update (distinct value → the board's
/// position effect re-runs) used to prove a queued premove is not fired early.
final _opponentToMoveAgain = _opponentToMove.copyWith(
  receivedAt: DateTime(2026, 1, 2),
);

/// The opponent has replied (…e5); it is now our turn and e2e4 is legal.
final _ourTurn = GameState(
  receivedAt: DateTime(2026, 1, 3),
  id: 'g1',
  status: .inProgress,
  ownSide: .white,
  currentSide: .white,
  fen: 'rnbqkbnr/pppp1ppp/8/4p3/8/8/PPPPPPPP/RNBQKBNR w KQkq e6 0 2',
  legalMoves: {
    'e2': {'e3', 'e4'}.lock,
  }.lock,
);

/// Our turn, but the queued e2e4 premove is no longer legal (only e2e3 is).
final _ourTurnPremoveIllegal = _ourTurn.copyWith(
  legalMoves: {
    'e2': {'e3'}.lock,
  }.lock,
);

/// Our turn with a white pawn one step from promotion on e8.
final _promotionOurTurn = GameState(
  receivedAt: DateTime(2026, 2),
  id: 'g2',
  status: .inProgress,
  ownSide: .white,
  currentSide: .white,
  fen: '4k3/4P3/8/8/8/8/8/4K3 w - - 0 1',
  legalMoves: {
    'e7': {'e8'}.lock,
  }.lock,
);

/// Centre of [square] in board pixels, white orientation (which is what
/// [RawBoard] uses for a white player).
Offset _squareOffset(WidgetTester tester, dc.Square square) {
  final board = tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));
  final sq = board.squareSize;
  final topLeft = tester.getTopLeft(
    find.byKey(const ValueKey('board-container')),
  );
  final x = square.file.toDouble();
  final y = (7 - square.rank).toDouble();

  return topLeft + Offset(x * sq + sq / 2, y * sq + sq / 2);
}

Future<void> _pump(
  WidgetTester tester, {
  required GameState gameState,
  required BoardPreferences prefs,
  required _OnMove onMove,
}) {
  return tester.pumpWidget(
    ProviderScope(
      // A null user makes the board fall back to default appearance without any
      // authenticated fetch; the preferences under test are injected directly.
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        boardPreferencesProvider.overrideWith((ref) => prefs),
      ],
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(
              width: 360,
              height: 360,
              child: RawBoard(gameState: gameState, onMove: onMove),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _queenTap(
  WidgetTester tester,
  dc.Square from,
  dc.Square to,
) async {
  await tester.tapAt(_squareOffset(tester, from));
  await tester.pump();
  await tester.tapAt(_squareOffset(tester, to));
  await tester.pump();
}

void main() {
  group('premove', () {
    const enabled = (premove: true, autoQueen: false);

    testWidgets('is queued during the opponent turn, then sent on ours', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final rec = _recorder();

      await _pump(
        tester,
        gameState: _opponentToMove,
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pump();

      await _queenTap(tester, dc.Square.e2, dc.Square.e4);

      // Queued, not sent — it is the opponent's move.
      expect(rec.moves, isEmpty);

      await _pump(
        tester,
        gameState: _ourTurn,
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pumpAndSettle();

      expect(rec.moves, hasLength(1));
      expect(rec.moves.single.from, 'e2');
      expect(rec.moves.single.to, 'e4');
      expect(rec.moves.single.uci, 'e2e4');
      expect(rec.moves.single.promotion, isNull);
    });

    testWidgets('stays queued while it is still the opponent turn', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final rec = _recorder();

      await _pump(
        tester,
        gameState: _opponentToMove,
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pump();

      await _queenTap(tester, dc.Square.e2, dc.Square.e4);

      // An interim update arrives, still the opponent's turn.
      await _pump(
        tester,
        gameState: _opponentToMoveAgain,
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pumpAndSettle();

      expect(rec.moves, isEmpty);

      await _pump(
        tester,
        gameState: _ourTurn,
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pumpAndSettle();

      expect(rec.moves, hasLength(1));
      expect(rec.moves.single.uci, 'e2e4');
    });

    testWidgets('is discarded when it is no longer legal on our turn', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final rec = _recorder();

      await _pump(
        tester,
        gameState: _opponentToMove,
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pump();

      await _queenTap(tester, dc.Square.e2, dc.Square.e4);

      await _pump(
        tester,
        gameState: _ourTurnPremoveIllegal,
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pumpAndSettle();

      expect(rec.moves, isEmpty);
    });

    testWidgets('does not survive into the next round', (tester) async {
      // A premove is made on one round's board; the next round starts on a
      // fresh one, very likely seated the other way round (EG-501). A client
      // that missed the frame ending round 1 keeps the live board, and with it
      // the queue.
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final rec = _recorder();

      await _pump(
        tester,
        gameState: _opponentToMove.copyWith(currentRoundNumber: 1),
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pump();

      await _queenTap(tester, dc.Square.e2, dc.Square.e4);

      await _pump(
        tester,
        gameState: _ourTurn.copyWith(currentRoundNumber: 2),
        prefs: enabled,
        onMove: rec.onMove,
      );
      await tester.pumpAndSettle();

      expect(rec.moves, isEmpty);
    });

    testWidgets('cannot be queued when the setting is off', (tester) async {
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final rec = _recorder();

      const disabled = (premove: false, autoQueen: false);

      await _pump(
        tester,
        gameState: _opponentToMove,
        prefs: disabled,
        onMove: rec.onMove,
      );
      await tester.pump();

      await _queenTap(tester, dc.Square.e2, dc.Square.e4);

      await _pump(
        tester,
        gameState: _ourTurn,
        prefs: disabled,
        onMove: rec.onMove,
      );
      await tester.pumpAndSettle();

      expect(rec.moves, isEmpty);
    });
  });

  group('auto-queen', () {
    testWidgets('on: a promotion is sent as a queen with no picker', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final rec = _recorder();

      const prefs = (premove: false, autoQueen: true);

      await _pump(
        tester,
        gameState: _promotionOurTurn,
        prefs: prefs,
        onMove: rec.onMove,
      );
      await tester.pump();

      await _queenTap(tester, dc.Square.e7, dc.Square.e8);
      await tester.pumpAndSettle();

      expect(rec.moves, hasLength(1));
      expect(rec.moves.single.uci, 'e7e8q');
      expect(rec.moves.single.promotion, Piece.whiteQueen);
    });

    testWidgets('off: a promotion opens the picker instead of sending', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(400, 400);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);

      final rec = _recorder();

      const prefs = (premove: false, autoQueen: false);

      await _pump(
        tester,
        gameState: _promotionOurTurn,
        prefs: prefs,
        onMove: rec.onMove,
      );
      await tester.pump();

      await _queenTap(tester, dc.Square.e7, dc.Square.e8);
      await tester.pumpAndSettle();

      // No move sent yet — the piece picker is awaiting a choice.
      expect(rec.moves, isEmpty);
    });
  });

  testWidgets(
    'when a rematch swaps the seats, the board turns and gives the player the other colour',
    (tester) async {
      const prefs = (premove: true, autoQueen: false);

      final rec = _recorder();

      cg.Chessboard board() =>
          tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));

      await _pump(
        tester,
        gameState: _opponentToMove.copyWith(currentRoundNumber: 1),
        prefs: prefs,
        onMove: rec.onMove,
      );

      expect(board().orientation, dc.Side.white);
      expect(board().controller.game.playerSide, cg.PlayerSide.white);

      // Round 2: the player who sat white sits black (EG-501).
      await _pump(
        tester,
        gameState: _opponentToMove.copyWith(
          receivedAt: DateTime(2026, 3),
          currentRoundNumber: 2,
          ownSide: .black,
          currentSide: .white,
          fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
        ),
        prefs: prefs,
        onMove: rec.onMove,
      );
      await tester.pump();

      expect(board().orientation, dc.Side.black);
      expect(board().controller.game.playerSide, cg.PlayerSide.black);
    },
  );
}
