import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/camera_tile.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/player_media_overlay.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/recording_video_view.dart';

import '../game/support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().recording.overlay;

/// The wide tier's video card between `you` (white) and `qwerty56` (black),
/// as `VideoBlock` feeds it to [ownNickname].
Widget _panel({required String? ownNickname, bool isSpectator = false}) =>
    RecordingVideoView(
      gameId: harnessGameId,
      recordable: true,
      whiteNickname: 'you',
      blackNickname: 'qwerty56',
      ownNickname: ownNickname,
      isSpectator: isSpectator,
      connect: false,
      isRecording: true,
    );

Future<void> _pump(WidgetTester tester, Widget panel) async {
  final room = await roomOutsideFakeClock(tester);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        recordingRoomProvider(
          harnessGameId,
        ).overrideWith(() => FakeRecordingRoom(room)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: panel)),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 16));
}

/// Taps the wide panel's tile named [nickname] and lets the overlay open. The
/// tiles' spinners never settle, so the dialog's transition is pumped through.
Future<void> _open(WidgetTester tester, String nickname) async {
  await tester.tap(
    find.descendant(of: find.byType(CameraTile), matching: find.text(nickname)),
  );
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets(
    "tapping the opponent's tile on the wide panel opens their share with a mute",
    (tester) async {
      await _pump(tester, _panel(ownNickname: 'you'));
      await _open(tester, 'qwerty56');

      expect(find.byType(PlayerMediaOverlayView), findsOneWidget);
      expect(find.text(_t.title(nickname: 'qwerty56')), findsOneWidget);
      expect(find.byKey(E2eKeys.gameMuteOpponent), findsOneWidget);
    },
  );

  testWidgets('tapping your own tile opens it without a mute', (tester) async {
    await _pump(tester, _panel(ownNickname: 'you'));
    await _open(tester, 'you');

    expect(find.byType(PlayerMediaOverlayView), findsOneWidget);
    expect(find.text(_t.title(nickname: 'you')), findsOneWidget);
    expect(find.byKey(E2eKeys.gameMuteOpponent), findsNothing);
  });

  testWidgets('a spectator opens a player without a mute', (tester) async {
    await _pump(tester, _panel(ownNickname: null, isSpectator: true));
    await _open(tester, 'qwerty56');

    expect(find.byType(PlayerMediaOverlayView), findsOneWidget);
    expect(find.byKey(E2eKeys.gameMuteOpponent), findsNothing);
  });
}
