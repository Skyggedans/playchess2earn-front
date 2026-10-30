import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

/// Whether spectators may see the player in the harness game, as the room
/// reads it.
bool _isVisible(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(GamePage)),
).read(spectatorAccessProvider(harnessGameId));

/// The tooltip over the compact bar's spectator switch.
String? _hint(WidgetTester tester) => tester
    .widget<Tooltip>(
      find
          .ancestor(
            of: find.byKey(E2eKeys.gameSpectatorAccess),
            matching: find.byType(Tooltip),
          )
          .first,
    )
    .message;

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('a player lets spectators see them from the compact bar', (
    tester,
  ) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(tester, width: 390, state: harnessGame(), room: room);

    expect(_isVisible(tester), isFalse);
    expect(_hint(tester), _t.spectatorsOffHint);

    await tester.tap(find.byKey(E2eKeys.gameSpectatorAccess));
    await tester.pump(const Duration(milliseconds: 16));

    expect(_isVisible(tester), isTrue);
    expect(_hint(tester), _t.spectatorsOnHint);
  });

  testWidgets('an unrecorded game has no spectator switch', (tester) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isRecordable: false),
      room: room,
    );

    expect(find.byKey(E2eKeys.gameSpectatorAccess), findsNothing);
  });

  testWidgets('a spectator has no spectator switch in the compact bar', (
    tester,
  ) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isSpectator: true, ownSide: null),
      room: room,
    );

    expect(find.byKey(E2eKeys.gameHideVideo), findsOneWidget);
    expect(find.byKey(E2eKeys.gameSpectatorAccess), findsNothing);
  });

  testWidgets('the narrowest phone fits the spectator switch beside Hide', (
    tester,
  ) async {
    // Rendering without an exception is not being visible: the switch must be
    // drawn whole, after Hide and inside the bar. The harness has no
    // GlobalUiScale, so every rect here is logical.
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 320,
      state: harnessGame(),
      room: room,
      overrides: [isScreenCaptureSupportedProvider.overrideWithValue(true)],
    );

    final hide = tester.getRect(find.byKey(E2eKeys.gameHideVideo));
    final spectators = tester.getRect(find.byKey(E2eKeys.gameSpectatorAccess));

    expect(tester.takeException(), isNull);
    expect(spectators.size, const Size(22, 22));
    expect(hide.right, lessThan(spectators.left));
    expect(spectators.right, lessThanOrEqualTo(320));
    expect(find.byIcon(Icons.desktop_windows_outlined), findsOneWidget);
  });
}
