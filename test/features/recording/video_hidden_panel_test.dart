import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/application/video_hidden.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/recording_video_view.dart';

import '../game/support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

/// The desktop video card for round [round], keyed by it exactly as
/// `VideoBlock` keys it — so a new round mounts a fresh panel.
Widget _panel(int round) => RecordingVideoView(
  key: ValueKey('$harnessGameId-$round'),
  gameId: harnessGameId,
  recordable: true,
  whiteNickname: 'you',
  blackNickname: 'qwerty56',
  ownNickname: 'you',
  isSpectator: false,
  connect: false,
  isRecording: true,
);

Future<void> _pump(
  WidgetTester tester,
  ProviderContainer container,
  int round,
) async {
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: _panel(round))),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 16));
}

void main() {
  testWidgets('a panel hidden in round 1 is still hidden in round 2', (
    tester,
  ) async {
    // The panel kept the choice in its own state, and each round of a rematch
    // mounts a new panel: the feeds came back every round, unasked.
    final room = await roomOutsideFakeClock(tester);
    final container = ProviderContainer(
      overrides: [
        recordingRoomProvider(
          harnessGameId,
        ).overrideWith(() => FakeRecordingRoom(room)),
      ],
    );

    addTearDown(container.dispose);

    await _pump(tester, container, 1);
    await tester.tap(find.text(_t.hide));
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text(_t.hiddenTitle), findsOneWidget);

    await _pump(tester, container, 2);

    expect(find.text(_t.hiddenTitle), findsOneWidget);
  });

  testWidgets('the panel answers to the same switch as the compact bar', (
    tester,
  ) async {
    final room = await roomOutsideFakeClock(tester);
    final container = ProviderContainer(
      overrides: [
        recordingRoomProvider(
          harnessGameId,
        ).overrideWith(() => FakeRecordingRoom(room)),
      ],
    );

    addTearDown(container.dispose);

    await _pump(tester, container, 1);

    container.read(videoHiddenProvider(harnessGameId).notifier).toggle();
    await tester.pump(const Duration(milliseconds: 16));

    expect(find.text(_t.hiddenTitle), findsOneWidget);
  });
}
