import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';

import 'support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

/// The camera tiles on screen, wherever this tier seats the players.
List<RecordingMiniTile> _tiles(WidgetTester tester) => tester
    .widgetList<RecordingMiniTile>(find.byType(RecordingMiniTile))
    .toList();

Future<void> _tapHide(WidgetTester tester) async {
  await tester.tap(find.byKey(E2eKeys.gameHideVideo));
  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('Hide on a phone hides both tiles around the board', (
    tester,
  ) async {
    // The button sat in the info bar and flipped its own label, while the
    // tiles a phone seats around the board were told `hidden: false` for
    // good — a control that drew itself as working and changed nothing.
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(tester, width: 390, state: harnessGame(), room: room);

    expect(_tiles(tester), hasLength(2));
    expect(_tiles(tester).any((tile) => tile.hidden), isFalse);

    await _tapHide(tester);

    expect(_tiles(tester).every((tile) => tile.hidden), isTrue);
    expect(find.text(_t.hiddenTitle), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Show brings both feeds back and takes the note away', (
    tester,
  ) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(tester, width: 390, state: harnessGame(), room: room);
    await _tapHide(tester);
    await _tapHide(tester);

    expect(_tiles(tester).any((tile) => tile.hidden), isFalse);
    expect(find.text(_t.hiddenTitle), findsNothing);
  });

  testWidgets('the feeds stay hidden when the window grows into a tablet', (
    tester,
  ) async {
    // The tablet seats the players inside the bar instead of around the
    // board: a different subtree, which local state would not survive.
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(tester, width: 390, state: harnessGame(), room: room);
    await _tapHide(tester);
    await resizeTo(tester, tabletWidth);

    expect(_tiles(tester), hasLength(2));
    expect(_tiles(tester).every((tile) => tile.hidden), isTrue);
    expect(find.text(_t.hiddenTitle), findsOneWidget);
  });

  testWidgets('tapping a hidden tile brings the feeds back', (tester) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(tester, width: 390, state: harnessGame(), room: room);
    await _tapHide(tester);
    await tester.tap(find.byType(RecordingMiniTile).first);
    await tester.pump(const Duration(milliseconds: 16));

    expect(_tiles(tester).any((tile) => tile.hidden), isFalse);
  });

  testWidgets('a game nobody records offers no Hide at all', (tester) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false),
    );

    expect(find.byKey(E2eKeys.gameHideVideo), findsNothing);
  });
}
