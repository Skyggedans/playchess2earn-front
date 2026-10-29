import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/domain/entities/move.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';

import 'support/game_page_harness.dart';

const _moves = IListConst([
  Move(number: 1, from: 'e2', to: 'e4', san: 'e4', uci: 'e2e4'),
  Move(number: 2, from: 'e7', to: 'e5', san: 'e5', uci: 'e7e5'),
]);

const _afterE4E5 =
    'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';

Future<void> _pumpTablet(WidgetTester tester) => pumpGamePage(
  tester,
  width: tabletWidth,
  state: harnessGame(
    isRecordable: false,
    history: _moves,
    fullMoves: 2,
    fen: _afterE4E5,
  ),
);

void main() {
  testWidgets('a tablet starts with the moves in one collapsed row', (
    tester,
  ) async {
    // The full table pushed the chat and the spectators down the rail on
    // every move.
    await _pumpTablet(tester);

    expect(find.byType(MovesCollapsible), findsOneWidget);
    expect(find.byType(HistoryBlock), findsNothing);
    expect(find.text('e4'), findsOneWidget);
    expect(find.byKey(E2eKeys.gameMovesExpand), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the collapsed row still carries the controls', (tester) async {
    await _pumpTablet(tester);

    expect(
      tester.widget<GameControls>(find.byType(GameControls)).style,
      GameControlsStyle.menu,
    );
  });

  testWidgets('Expand opens the full move table, Collapse folds it back', (
    tester,
  ) async {
    await _pumpTablet(tester);

    await tester.tap(find.byKey(E2eKeys.gameMovesExpand));
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(HistoryBlock), findsOneWidget);
    expect(find.byKey(E2eKeys.gameMovesCollapse), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.gameMovesCollapse));
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(HistoryBlock), findsNothing);
    expect(find.byKey(E2eKeys.gameMovesExpand), findsOneWidget);
  });

  testWidgets('a phone keeps its own move bar', (tester) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false, history: _moves),
    );

    expect(find.byType(MovesCollapsible), findsNothing);
    expect(find.byType(MoveBarBlock), findsOneWidget);
  });
}
