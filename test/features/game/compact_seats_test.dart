import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/seat_metrics.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/seat_order.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';

import 'support/game_page_harness.dart';

double _x(WidgetTester tester, String nickname) =>
    tester.getCenter(find.byKey(E2eKeys.gameSeat(nickname))).dx;

void main() {
  group('SeatMetrics', () {
    test('a tablet gets the mockup\'s 54px tile and 19px clock', () {
      final metrics = SeatMetrics.of(1000);

      expect(metrics.tileSize, 54);
      expect(metrics.badgeSize, 18);
      expect(metrics.clockFontSize, 19);
    });

    test('a phone keeps 44 and 16', () {
      final metrics = SeatMetrics.of(600);

      expect(metrics.tileSize, 44);
      expect(metrics.badgeSize, 14);
      expect(metrics.clockFontSize, 16);
    });

    test('a small phone tightens to 32 and 15', () {
      final metrics = SeatMetrics.of(400);

      expect(metrics.tileSize, 32);
      expect(metrics.clockFontSize, 15);
      expect(metrics.isTight, isTrue);
    });
  });

  group('seatsFor', () {
    test('white sits at the bottom for white and for a spectator', () {
      expect(seatsFor(own: .white, isFlipped: false), (
        top: GameSide.black,
        bottom: GameSide.white,
      ));
      expect(seatsFor(own: null, isFlipped: false).bottom, GameSide.white);
    });

    test('black sits at the bottom for black', () {
      expect(seatsFor(own: .black, isFlipped: false).bottom, GameSide.black);
    });

    test('a flip swaps the seats', () {
      expect(seatsFor(own: .white, isFlipped: true).bottom, GameSide.black);
      expect(seatsFor(own: .black, isFlipped: true).bottom, GameSide.white);
    });
  });

  testWidgets('a tablet grows the tiles and clocks', (tester) async {
    // A 1024px tablet got exactly what a 600px phone got.
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: harnessGame(),
      room: room,
    );

    expect(
      tester.getSize(find.byType(RecordingMiniTile).first),
      const Size.square(54),
    );

    // As painted: the clock's figures take their style from the animated
    // default style around them, which eases their colour between turns.
    final clock = tester.renderObject<RenderParagraph>(
      find.text('05:00').first,
    );

    expect(clock.text.style?.fontSize, 19);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a white player on a tablet sits on the right', (tester) async {
    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: harnessGame(isRecordable: false),
      overrides: [stackedLayout],
    );

    expect(
      _x(tester, harnessWhite.nickname),
      greaterThan(_x(tester, harnessBlack.nickname)),
    );
  });

  testWidgets('a black player on a tablet sits on the right too', (
    tester,
  ) async {
    // The bar was white-left for everyone: black saw themselves on the
    // opponent's half, across from the board's own orientation.
    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: harnessGame(isRecordable: false, ownSide: .black),
      overrides: [stackedLayout],
    );

    expect(
      _x(tester, harnessBlack.nickname),
      greaterThan(_x(tester, harnessWhite.nickname)),
    );
  });

  testWidgets('flipping the board swaps the seats in the bar', (tester) async {
    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: harnessGame(isRecordable: false),
      overrides: [stackedLayout],
    );

    ProviderScope.containerOf(
      tester.element(find.byType(GamePage)),
    ).read(boardFlippedProvider(harnessGameId).notifier).toggle();
    await tester.pump(const Duration(milliseconds: 16));

    expect(
      _x(tester, harnessBlack.nickname),
      greaterThan(_x(tester, harnessWhite.nickname)),
    );
  });

  testWidgets('a spectator sees white on the right, as the board has it', (
    tester,
  ) async {
    await pumpGamePage(
      tester,
      width: tabletWidth,
      state: harnessGame(isRecordable: false, isSpectator: true, ownSide: null),
      overrides: [stackedLayout],
    );

    expect(
      _x(tester, harnessWhite.nickname),
      greaterThan(_x(tester, harnessBlack.nickname)),
    );
  });

  testWidgets('a phone keys both seats around the board', (tester) async {
    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false),
    );

    expect(find.byKey(E2eKeys.gameSeat(harnessWhite.nickname)), findsOneWidget);
    expect(find.byKey(E2eKeys.gameSeat(harnessBlack.nickname)), findsOneWidget);
  });
}
