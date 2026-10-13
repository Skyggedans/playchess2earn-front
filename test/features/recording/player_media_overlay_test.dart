import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/player_media_overlay.dart';

final _t = AppLocale.en.buildSync().recording.overlay;

Future<void> _pump(WidgetTester tester, PlayerMediaOverlayView view) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(body: Center(child: view)),
      ),
    ),
  );
}

void main() {
  testWidgets('the overlay names the player and the state of each device', (
    tester,
  ) async {
    await _pump(
      tester,
      PlayerMediaOverlayView(
        nickname: 'qwerty56',
        media: (isCameraOn: false, isMicOn: true, isSpeaking: false),
        onClose: () {},
      ),
    );

    expect(find.text(_t.title(nickname: 'qwerty56')), findsOneWidget);
    expect(find.text(_t.cameraOff), findsOneWidget);
    expect(find.text(_t.micOn), findsOneWidget);
  });

  testWidgets('a player looking at the opponent can mute them from here', (
    tester,
  ) async {
    var toggles = 0;

    await _pump(
      tester,
      PlayerMediaOverlayView(
        nickname: 'qwerty56',
        media: (isCameraOn: true, isMicOn: true, isSpeaking: false),
        isMuted: false,
        onToggleMute: () => toggles++,
        onClose: () {},
      ),
    );

    expect(find.text(_t.mute(nickname: 'qwerty56')), findsOneWidget);

    await tester.tap(find.byKey(E2eKeys.gameMuteOpponent));

    expect(toggles, 1);
  });

  testWidgets('an opponent already muted here offers Unmute', (tester) async {
    await _pump(
      tester,
      PlayerMediaOverlayView(
        nickname: 'qwerty56',
        media: (isCameraOn: true, isMicOn: true, isSpeaking: false),
        isMuted: true,
        onToggleMute: () {},
        onClose: () {},
      ),
    );

    expect(find.text(_t.unmute(nickname: 'qwerty56')), findsOneWidget);
  });

  testWidgets('without a mute action there is no mute button', (tester) async {
    // A spectator, or a player looking at their own camera.
    await _pump(
      tester,
      PlayerMediaOverlayView(
        nickname: 'you',
        media: (isCameraOn: true, isMicOn: true, isSpeaking: false),
        onClose: () {},
      ),
    );

    expect(find.byKey(E2eKeys.gameMuteOpponent), findsNothing);
  });

  testWidgets('the close button closes', (tester) async {
    var closes = 0;

    await _pump(
      tester,
      PlayerMediaOverlayView(
        nickname: 'qwerty56',
        media: null,
        onClose: () => closes++,
      ),
    );

    await tester.tap(find.byKey(E2eKeys.gameMediaClose));

    expect(closes, 1);
  });
}
