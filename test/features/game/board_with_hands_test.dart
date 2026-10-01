import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/pocket_bar.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// After 1.e4 d5 2.exd5 Qxd5 a pawn waits in each hand — the FEN as the
/// server writes it, the hands after the eighth rank.
const _crazyhouse =
    'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR/Pp w KQkq - 0 3';

const _boardKey = ValueKey('board');

Future<void> _pump(
  WidgetTester tester, {
  required String? fen,
  GameSide bottom = .white,
  double width = 240,
}) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: Align(
              alignment: .topLeft,
              child: SizedBox(
                width: width,
                child: BoardWithHands(
                  fen: fen,
                  bottom: bottom,
                  board: SizedBox.square(key: _boardKey, dimension: width),
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
}

Finder _slot(String side) => find.byKey(E2eKeys.pocketSlot(side, 'pawn'));

String? _count(WidgetTester tester, String side) {
  final badge = find.descendant(
    of: find.byKey(E2eKeys.pocketCount(side, 'pawn')),
    matching: find.byType(Text),
  );

  return badge.evaluate().isEmpty ? null : tester.widget<Text>(badge).data;
}

void main() {
  testWidgets('a crazyhouse preview shows the hand of the side at the top '
      'above the board, the other below', (tester) async {
    await _pump(tester, fen: _crazyhouse);

    final board = tester.getRect(find.byKey(_boardKey));

    expect(tester.getRect(_slot('black')).bottom, lessThanOrEqualTo(board.top));
    expect(
      tester.getRect(_slot('white')).top,
      greaterThanOrEqualTo(board.bottom),
    );
    expect(_count(tester, 'black'), '1');
    expect(_count(tester, 'white'), '1');
  });

  testWidgets('a board seen from black takes the hands with it', (
    tester,
  ) async {
    await _pump(tester, fen: _crazyhouse, bottom: .black);

    final board = tester.getRect(find.byKey(_boardKey));

    expect(tester.getRect(_slot('white')).bottom, lessThanOrEqualTo(board.top));
    expect(
      tester.getRect(_slot('black')).top,
      greaterThanOrEqualTo(board.bottom),
    );
  });

  testWidgets("bishop's bracketed hands read the same", (tester) async {
    await _pump(
      tester,
      fen: 'rnb1kbnr/ppp1pppp/8/3q4/8/8/PPPP1PPP/RNBQKBNR[Pp] w KQkq - 0 3',
    );

    expect(_count(tester, 'black'), '1');
    expect(_count(tester, 'white'), '1');
  });

  testWidgets('a crazyhouse board with empty hands still keeps both rows', (
    tester,
  ) async {
    // The start position: rows that came and went with the first capture
    // would make the card jump.
    await _pump(
      tester,
      fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR/ w KQkq - 0 1',
    );

    expect(_slot('black'), findsOneWidget);
    expect(_slot('white'), findsOneWidget);
    expect(_count(tester, 'white'), isNull);
  });

  testWidgets('any other board — or none yet — is the board alone', (
    tester,
  ) async {
    await _pump(
      tester,
      fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
    );

    expect(_slot('white'), findsNothing);
    expect(_slot('black'), findsNothing);
    expect(find.byKey(_boardKey), findsOneWidget);

    await _pump(tester, fen: null);

    expect(_slot('white'), findsNothing);
    expect(find.byKey(_boardKey), findsOneWidget);
  });

  testWidgets('a preview only shows its hands: nothing in them drags', (
    tester,
  ) async {
    await _pump(tester, fen: _crazyhouse);

    expect(_slot('white'), findsOneWidget);
    expect(
      find.descendant(
        of: _slot('white'),
        matching: find.byWidgetPredicate((widget) => widget is Draggable),
      ),
      findsNothing,
    );
  });

  testWidgets('a thumbnail keeps both hands inside its width, still legible', (
    tester,
  ) async {
    await _pump(tester, fen: _crazyhouse, width: 56);

    expect(tester.takeException(), isNull);

    for (final side in ['white', 'black']) {
      final row = tester.getRect(
        find.ancestor(of: _slot(side), matching: find.byType(PocketBar)),
      );

      expect(row.left, greaterThanOrEqualTo(0));
      expect(row.right, lessThanOrEqualTo(56));
      expect(tester.getSize(_slot(side)).width, greaterThanOrEqualTo(11));
    }
  });
}
