import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';

import 'support/game_page_harness.dart';

/// A link can open the phone's game page on a section other than the board —
/// `?tab=chat` straight into the conversation, as the mockup's own pages do
/// (EG-749).
void main() {
  Future<void> open(WidgetTester tester, {String? tab}) => pumpGamePage(
    tester,
    width: 390,
    state: harnessGame(isRecordable: false),
    tab: tab,
  );

  testWidgets('?tab=chat opens the phone on the chat', (tester) async {
    await open(tester, tab: 'chat');

    expect(find.byType(ChatBlock), findsOneWidget);
    expect(find.byType(MoveBarBlock), findsNothing);
    expect(tester.takeException(), isNull);
  });

  for (final tab in [null, 'game', 'analysis', 'nonsense']) {
    testWidgets('?tab=$tab opens the phone on the board', (tester) async {
      await open(tester, tab: tab);

      expect(find.byType(MoveBarBlock), findsOneWidget);
      expect(find.byType(ChatBlock), findsNothing);
    });
  }

  testWidgets('the tab stays a starting point, not a lock', (tester) async {
    await open(tester, tab: 'chat');

    await tester.tap(find.text('Game'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(find.byType(MoveBarBlock), findsOneWidget);
  });

  test('the route carries the tab as a query parameter', () {
    expect(const GameRoute('g1', tab: 'chat').location, '/g1?tab=chat');
  });
}
