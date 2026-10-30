import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/application/spectator_access.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/recording_video_view.dart';
import 'package:playchess2earn/src/features/settings/integration/providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../game/support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

/// The wide tier's video card between `you` (white) and `qwerty56` (black),
/// seen by `you` or, with [isSpectator], by someone watching.
Widget _panel({bool isSpectator = false}) => RecordingVideoView(
  gameId: harnessGameId,
  recordable: true,
  whiteNickname: 'you',
  blackNickname: 'qwerty56',
  ownNickname: isSpectator ? null : 'you',
  isSpectator: isSpectator,
  connect: false,
  isRecording: true,
);

/// Pumps [panel] for a player whose settings keep them from spectators.
Future<void> _pump(WidgetTester tester, Widget panel) async {
  final room = await roomOutsideFakeClock(tester);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        recordingRoomProvider(
          harnessGameId,
        ).overrideWith(() => FakeRecordingRoom(room)),
        isShownToSpectatorsByDefaultProvider.overrideWithValue(false),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 320, child: panel),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 16));
}

/// Whether spectators may see the player in the harness game, as the room
/// reads it.
bool _isVisible(WidgetTester tester) => ProviderScope.containerOf(
  tester.element(find.byType(RecordingVideoView)),
).read(spectatorAccessProvider(harnessGameId));

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('the video panel offers a player the spectator switch', (
    tester,
  ) async {
    await _pump(tester, _panel());

    final toggle = find.byKey(E2eKeys.gameSpectatorAccess);

    expect(find.text(_t.spectatorsCanSee), findsOneWidget);
    expect(_isVisible(tester), isFalse);

    await tester.tap(toggle);
    await tester.pump(const Duration(milliseconds: 16));

    expect(_isVisible(tester), isTrue);
    expect(
      tester
          .widget<Switch>(
            find.descendant(of: toggle, matching: find.byType(Switch)),
          )
          .value,
      isTrue,
    );
  });

  testWidgets('a spectator gets no spectator switch', (tester) async {
    await _pump(tester, _panel(isSpectator: true));

    expect(find.text(_t.spectatorsCanSee), findsNothing);
    expect(find.byKey(E2eKeys.gameSpectatorAccess), findsNothing);
  });
}
