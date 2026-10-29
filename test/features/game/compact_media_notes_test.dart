import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/recording/integration/media_adapter.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';

import 'support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

/// A player who muted the opponent before the page was drawn.
class _OpponentAlreadyMuted extends MutedPlayers {
  @override
  Set<String> build(String gameId) => {harnessBlack.nickname};
}

void main() {
  testWidgets('a player is told about the opponent\'s camera', (tester) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(tester, width: 390, state: harnessGame(), room: room);

    final note = tester.widget<OpponentCameraNote>(
      find.byType(OpponentCameraNote),
    );

    expect(note.nickname, harnessBlack.nickname);
  });

  testWidgets('the black player is told about white\'s camera', (tester) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(ownSide: .black),
      room: room,
    );

    final note = tester.widget<OpponentCameraNote>(
      find.byType(OpponentCameraNote),
    );

    expect(note.nickname, harnessWhite.nickname);
  });

  testWidgets('a spectator has no opponent to be told about', (tester) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isSpectator: true, ownSide: null),
      room: room,
    );

    expect(find.byType(OpponentCameraNote), findsNothing);
  });

  testWidgets('hiding the feeds here replaces the opponent note', (
    tester,
  ) async {
    // The mockup shows one note at a time: once this viewer hid the feeds,
    // what the opponent's camera does is not news.
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(tester, width: 390, state: harnessGame(), room: room);
    await tester.tap(find.byKey(E2eKeys.gameHideVideo));
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(OpponentCameraNote), findsNothing);
    expect(find.byType(VideoHiddenNote), findsOneWidget);
  });

  testWidgets('a player gets the voice line about the opponent', (
    tester,
  ) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(tester, width: 390, state: harnessGame(), room: room);

    expect(
      tester.widget<VoiceNote>(find.byType(VoiceNote)).peerNickname,
      harnessBlack.nickname,
    );
  });

  testWidgets('a spectator gets no voice line', (tester) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 390,
      state: harnessGame(isSpectator: true, ownSide: null),
      room: room,
    );

    expect(find.byType(VoiceNote), findsNothing);
  });

  testWidgets('the narrowest phone fits a muted opponent and hidden feeds', (
    tester,
  ) async {
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 320,
      state: harnessGame(),
      room: room,
      overrides: [
        mutedPlayersProvider(
          harnessGameId,
        ).overrideWith(_OpponentAlreadyMuted.new),
      ],
    );
    await tester.tap(find.byKey(E2eKeys.gameHideVideo));
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.byType(VideoHiddenNote), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the narrowest phone fits three channels with Hide as an icon', (
    tester,
  ) async {
    // The first row was already full at 320px (EG-568). The screen glyph's
    // room comes from Hide's word: the eye and its colour still say Show or
    // Hide, and the word moves into the tooltip.
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 320,
      state: harnessGame(),
      room: room,
      overrides: [isScreenCaptureSupportedProvider.overrideWithValue(true)],
    );

    final hideTooltip = find
        .ancestor(
          of: find.byKey(E2eKeys.gameHideVideo),
          matching: find.byType(Tooltip),
        )
        .first;

    expect(tester.takeException(), isNull);
    expect(find.byIcon(Icons.desktop_windows_outlined), findsOneWidget);
    expect(tester.widget<Tooltip>(hideTooltip).message, _t.hide);
    expect(find.text(_t.hide), findsNothing);
  });

  testWidgets('the narrowest phone draws all three channels whole, in order, '
      'clear of the REC dot', (tester) async {
    // Not throwing is not being visible: a chip that clipped or overlapped
    // its glyphs would raise no overflow. The game is live and recordable, so
    // the REC dot is drawn too, and the camera glyph must stop short of it —
    // about 7.5px short when this was measured. The harness has no
    // GlobalUiScale, so every rect here is logical.
    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: 320,
      state: harnessGame(),
      room: room,
      overrides: [isScreenCaptureSupportedProvider.overrideWithValue(true)],
    );

    final chip = find.byKey(E2eKeys.gameRecChip);
    final chipRect = tester.getRect(chip);

    Rect inChip(Finder finder) =>
        tester.getRect(find.descendant(of: chip, matching: finder));

    final screen = inChip(find.byIcon(Icons.desktop_windows_outlined));
    final microphone = inChip(find.byIcon(Icons.mic_none_outlined));
    final camera = inChip(find.byIcon(Icons.videocam_outlined));
    final recDot = inChip(find.byType(PulsingDot));

    expect(tester.takeException(), isNull);
    expect(screen.size, const Size(14, 14));
    expect(microphone.size, const Size(14, 14));
    expect(camera.size, const Size(14, 14));
    expect(screen.right, lessThan(microphone.left));
    expect(microphone.right, lessThan(camera.left));
    expect(camera.right, lessThan(recDot.left));
    expect(screen, _inside(chipRect));
    expect(microphone, _inside(chipRect));
    expect(camera, _inside(chipRect));
    expect(recDot, _inside(chipRect));
  });

  testWidgets('a phone just wider than the narrowest keeps Hide\'s word', (
    tester,
  ) async {
    // Only the narrowest phones trade the word for a tooltip; every phone and
    // tablet above Breakpoints.tinyPhone still reads it. The first whole
    // pixel above that rung is the tightest row the word has to fit in.
    const width = 384.0;

    expect(width, greaterThan(Breakpoints.tinyPhone));

    final room = await roomOutsideFakeClock(tester);

    await pumpGamePage(
      tester,
      width: width,
      state: harnessGame(),
      room: room,
      overrides: [isScreenCaptureSupportedProvider.overrideWithValue(true)],
    );

    final hide = find.byKey(E2eKeys.gameHideVideo);

    final hideTooltip = find.ancestor(
      of: hide,
      matching: find.byWidgetPredicate(
        (widget) => widget is Tooltip && widget.message == _t.hide,
      ),
    );

    expect(tester.takeException(), isNull);
    expect(find.descendant(of: hide, matching: find.text(_t.hide)), findsOne);
    expect(hideTooltip, findsNothing);
  });
}

/// Matches a rect drawn wholly inside [outer].
Matcher _inside(Rect outer) => predicate<Rect>(
  (rect) => outer.intersect(rect) == rect,
  'a rect inside $outer',
);
