import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/application/game_layout_controller.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/compact_game_layout.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_page_harness.dart';

/// A device that chose [_layout] before the page opened.
class _Chosen extends GameLayoutController {
  _Chosen(this._layout);

  final CompactGameLayout _layout;

  @override
  CompactGameLayout build() => _layout;
}

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  required CompactGameLayout layout,
  double height = 1400,
  bool isCrazyhouse = false,
}) => pumpGamePage(
  tester,
  width: width,
  height: height,
  state: harnessGame(
    isRecordable: false,
    variant: isCrazyhouse ? .crazyHouse : .classic,
  ),
  overrides: [gameLayoutControllerProvider.overrideWith(() => _Chosen(layout))],
);

void _expectEachSeatOnce() {
  expect(find.byKey(E2eKeys.gameSeat(harnessWhite.nickname)), findsOneWidget);
  expect(find.byKey(E2eKeys.gameSeat(harnessBlack.nickname)), findsOneWidget);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('Auto keeps a phone split around the board', (tester) async {
    await _pump(tester, width: 390, layout: .auto);

    expect(find.byType(BoardPlayerStrip), findsNWidgets(2));
    _expectEachSeatOnce();
  });

  testWidgets('Auto seats a tablet\'s players around the board too', (
    tester,
  ) async {
    await _pump(tester, width: tabletWidth, layout: .auto);

    expect(find.byType(BoardPlayerStrip), findsNWidgets(2));
    _expectEachSeatOnce();
  });

  testWidgets('a stacked tablet keeps both players and the score in one row', (
    tester,
  ) async {
    await _pump(tester, width: tabletWidth, layout: .stacked);

    final white = tester.getRect(
      find.byKey(E2eKeys.gameSeat(harnessWhite.nickname)),
    );

    final black = tester.getRect(
      find.byKey(E2eKeys.gameSeat(harnessBlack.nickname)),
    );

    final score = tester.getRect(find.byKey(E2eKeys.gameH2h));

    expect(score.center.dy, closeTo(white.center.dy, 1));
    expect(score.center.dy, closeTo(black.center.dy, 1));
    expect(score.left, greaterThan(black.right));
    expect(score.right, lessThan(white.left));
  });

  testWidgets('a phone can stack both players in the bar', (tester) async {
    await _pump(tester, width: 390, layout: .stacked);

    expect(find.byType(BoardPlayerStrip), findsNothing);
    _expectEachSeatOnce();
    expect(find.byKey(E2eKeys.gameH2h), findsOneWidget);
    expect(find.byType(MoveBarBlock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the narrowest phone fits the stacked layout', (tester) async {
    await _pump(tester, width: 320, layout: .stacked);

    expect(tester.takeException(), isNull);
  });

  testWidgets('a tablet can seat the players around the board', (tester) async {
    await _pump(tester, width: tabletWidth, height: 800, layout: .split);

    expect(find.byType(BoardPlayerStrip), findsNWidgets(2));
    _expectEachSeatOnce();
    expect(find.byKey(E2eKeys.gameH2h), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a split tablet fits the board and both seats in the window', (
    tester,
  ) async {
    // The board is fitted to the window's height; seats around it that it
    // did not leave room for would put the user's own clock under the fold.
    await _pump(tester, width: tabletWidth, height: 800, layout: .split);
    // The board is fitted on the frame after it was first measured.
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      tester.getRect(find.byType(BoardPlayerStrip).last).bottom,
      lessThanOrEqualTo(800),
    );
  });

  testWidgets('a split tablet keeps the crazyhouse hands at the board', (
    tester,
  ) async {
    await _pump(
      tester,
      width: tabletWidth,
      height: 800,
      layout: .split,
      isCrazyhouse: true,
    );

    expect(find.byType(BoardPocket), findsNWidgets(2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('changing the layout mid-game draws nobody twice', (
    tester,
  ) async {
    await _pump(tester, width: 390, layout: .auto);

    ProviderScope.containerOf(
      tester.element(find.byType(GamePage)),
    ).read(gameLayoutControllerProvider.notifier).set(.stacked);
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(BoardPlayerStrip), findsNothing);
    _expectEachSeatOnce();
  });

  testWidgets('a closed result card stays closed through a layout change', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false, status: .resigned),
      overrides: [
        gameLayoutControllerProvider.overrideWith(() => _Chosen(.auto)),
      ],
    );

    final container = ProviderScope.containerOf(
      tester.element(find.byType(GamePage)),
    );

    container
        .read(resultPopupDismissedProvider(harnessGameId).notifier)
        .dismiss();
    await tester.pump(const Duration(milliseconds: 16));
    container.read(gameLayoutControllerProvider.notifier).set(.stacked);
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byKey(E2eKeys.gameResult), findsNothing);
  });
}
