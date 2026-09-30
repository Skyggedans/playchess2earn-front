// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/pocket_bar.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
import 'package:playchess2earn/src/features/settings/integration/board_preferences.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

const _boardSize = 360.0;

/// White to move with a pawn in hand and no piece move at all: the king in
/// the corner is boxed in by the queen on b3. Dropping the pawn is the only
/// thing white can do — the position EG-464 lost games on time in.
final _onlyDrops = GameState(
  receivedAt: DateTime(2026, 9, 30),
  id: 'g1',
  status: .inProgress,
  ownSide: .white,
  currentSide: .white,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(id: 'g1', variant: .crazyHouse),
  fen: '7k/8/8/8/8/1q6/8/K7[P] w - - 0 30',
  pockets: {Piece.whitePawn: 1}.lock,
  legalDrops: {
    PieceRole.pawn: {'c3', 'd4'}.lock,
  }.lock,
);

/// The same board a ply earlier: black to move, white's pawn in hand.
final _opponentToMove = _onlyDrops.copyWith(
  receivedAt: DateTime(2026, 9, 29),
  currentSide: .black,
  legalDrops: const IMapConst({}),
);

typedef _Drop = (PieceRole, String);

Future<void> _pump(
  WidgetTester tester, {
  required GameState gameState,
  required List<_Drop> drops,
  BoardPreferences prefs = (premove: false, autoQueen: true),
  PieceRole? dropRole,
  VoidCallback? onDropRoleUsed,
}) async {
  tester.view.physicalSize = const Size(500, 700);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        boardPreferencesProvider.overrideWith((ref) => prefs),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: Column(
              children: [
                PocketBar(
                  side: .white,
                  pockets: gameState.pockets,
                  pieceAssets: cg.PieceSet.merida.assets,
                  squareSize: _boardSize / 8,
                  onSelect: (_) {},
                ),
                const SizedBox(height: 40),
                SizedBox(
                  width: _boardSize,
                  height: _boardSize,
                  child: RawBoard(
                    gameState: gameState,
                    onDrop: (role, square) => drops.add((role, square)),
                    dropRole: dropRole,
                    onDropRoleUsed: onDropRoleUsed,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

/// Centre of [square] on the board, white at the bottom.
Offset _square(WidgetTester tester, String square) {
  final board = tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));
  final size = board.squareSize;
  final topLeft = tester.getTopLeft(find.byType(cg.Chessboard));
  final file = square.codeUnitAt(0) - 'a'.codeUnitAt(0);
  final rank = int.parse(square[1]) - 1;

  return topLeft + Offset(file * size + size / 2, (7 - rank) * size + size / 2);
}

Future<void> _dragPawnTo(WidgetTester tester, String square) async {
  final from = tester.getCenter(
    find.byKey(E2eKeys.pocketSlot('white', 'pawn')),
  );
  final to = _square(tester, square);
  final gesture = await tester.startGesture(from);

  await tester.pump();
  await gesture.moveTo(Offset.lerp(from, to, 0.5)!);
  await tester.pump();
  await gesture.moveTo(to);
  await tester.pump();
  await gesture.up();
  await tester.pump();
}

void main() {
  testWidgets(
    'GR-DROP-07: a side with only drops to play drops a piece from the hand',
    (tester) async {
      final drops = <_Drop>[];

      await _pump(tester, gameState: _onlyDrops, drops: drops);
      await _dragPawnTo(tester, 'd4');

      expect(drops, [(PieceRole.pawn, 'd4')]);
    },
  );

  testWidgets('a piece dropped where it may not go is not sent', (
    tester,
  ) async {
    final drops = <_Drop>[];

    await _pump(tester, gameState: _onlyDrops, drops: drops);
    await _dragPawnTo(tester, 'a2');

    expect(drops, isEmpty);
  });

  testWidgets('a piece chosen by a tap goes to the square tapped next', (
    tester,
  ) async {
    final drops = <_Drop>[];
    var usedChoices = 0;

    await _pump(
      tester,
      gameState: _onlyDrops,
      drops: drops,
      dropRole: .pawn,
      onDropRoleUsed: () => usedChoices++,
    );
    await tester.tapAt(_square(tester, 'c3'));
    await tester.pump();

    expect(drops, [(PieceRole.pawn, 'c3')]);
    expect(usedChoices, 1);
  });

  testWidgets(
    'a tap where the chosen piece may not go lets the choice go, sending nothing',
    (tester) async {
      final drops = <_Drop>[];
      var usedChoices = 0;

      await _pump(
        tester,
        gameState: _onlyDrops,
        drops: drops,
        dropRole: .pawn,
        onDropRoleUsed: () => usedChoices++,
      );
      await tester.tapAt(_square(tester, 'a2'));
      await tester.pump();

      expect(drops, isEmpty);
      expect(usedChoices, 1);
    },
  );

  testWidgets('a chosen piece dots the squares it may go to, in turn only', (
    tester,
  ) async {
    await _pump(tester, gameState: _onlyDrops, drops: [], dropRole: .pawn);

    expect(find.byKey(const ValueKey('drop-dot:c3')), findsOneWidget);
    expect(find.byKey(const ValueKey('drop-dot:d4')), findsOneWidget);

    // Out of turn the position's drops are the opponent's.
    await tester.pumpWidget(const SizedBox());
    await _pump(
      tester,
      gameState: _opponentToMove.copyWith(
        legalDrops: {
          PieceRole.pawn: {'h5'}.lock,
        }.lock,
      ),
      drops: [],
      dropRole: .pawn,
    );

    expect(find.byKey(const ValueKey('drop-dot:h5')), findsNothing);
  });

  testWidgets('out of turn a drop waits as a premove, and goes on our turn', (
    tester,
  ) async {
    final drops = <_Drop>[];
    const premoves = (premove: true, autoQueen: true);

    await _pump(
      tester,
      gameState: _opponentToMove,
      drops: drops,
      prefs: premoves,
    );
    await _dragPawnTo(tester, 'd4');

    expect(drops, isEmpty);

    await _pump(tester, gameState: _onlyDrops, drops: drops, prefs: premoves);
    await tester.pumpAndSettle();

    expect(drops, [(PieceRole.pawn, 'd4')]);
  });

  testWidgets('a premove drop the turn no longer allows is let go', (
    tester,
  ) async {
    final drops = <_Drop>[];
    const premoves = (premove: true, autoQueen: true);

    await _pump(
      tester,
      gameState: _opponentToMove,
      drops: drops,
      prefs: premoves,
    );
    await _dragPawnTo(tester, 'e5');

    await _pump(tester, gameState: _onlyDrops, drops: drops, prefs: premoves);
    await tester.pumpAndSettle();

    expect(drops, isEmpty);
  });

  testWidgets('the last move, a drop, is shown on the square it landed on', (
    tester,
  ) async {
    await _pump(
      tester,
      gameState: _onlyDrops.copyWith(
        lastMove: const Move(number: 59, to: 'b3', uci: 'Q@b3', san: 'Q@b3'),
      ),
      drops: [],
    );

    final board = tester.widget<cg.Chessboard>(find.byType(cg.Chessboard));

    expect(
      board.controller.lastMove,
      const dc.DropMove(to: dc.Square.b3, role: .queen),
    );
  });

  test('a king in check is found on a crazyhouse board, hands and all', () {
    // Black's king on e8, checked down the e-file; bishop writes the hands
    // in brackets, scalachess after the eighth rank.
    expect(
      checkedKingOf('4k3/8/8/8/8/8/8/4R1K1[n] b - - 0 1', .black),
      dc.Square.e8,
    );
    expect(
      checkedKingOf('4k3/8/8/8/8/8/8/4R1K1/n b - - 0 1', .black),
      dc.Square.e8,
    );
  });
}
