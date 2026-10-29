import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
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
}
