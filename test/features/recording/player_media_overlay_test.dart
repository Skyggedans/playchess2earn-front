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
        media: (
          isCameraOn: false,
          isMicOn: true,
          isSpeaking: false,
          isScreenOn: false,
          isPrivate: false,
        ),
        onClose: () {},
      ),
    );

    expect(find.text(_t.title(nickname: 'qwerty56')), findsOneWidget);
    expect(find.text(_t.cameraOff), findsOneWidget);
    expect(find.text(_t.micOn), findsOneWidget);
  });

  testWidgets('a shared screen is shown large with the camera beside it', (
    tester,
  ) async {
    // Each feed fills the box it is given: an unsized SizedBox measures 0 in
    // a loose one, so the sizes below are the boxes the overlay lays out.
    await _pump(
      tester,
      PlayerMediaOverlayView(
        nickname: 'qwerty56',
        media: (
          isCameraOn: true,
          isMicOn: true,
          isSpeaking: false,
          isScreenOn: true,
          isPrivate: false,
        ),
        screen: const SizedBox.expand(key: Key('screen')),
        video: const SizedBox.expand(key: Key('camera')),
        onClose: () {},
      ),
    );

    final screen = find.byKey(const Key('screen'));
    final camera = find.byKey(const Key('camera'));

    expect(
      tester.getSize(screen).width,
      greaterThan(tester.getSize(camera).width * 3),
    );
    expect(
      tester.getRect(camera).top,
      greaterThanOrEqualTo(tester.getRect(screen).bottom),
    );
    expect(find.text(_t.cameraLabel), findsOneWidget);
    expect(find.text(_t.screenOn), findsOneWidget);
    expect(_t.title(nickname: 'qwerty56'), "qwerty56's share");
    expect(find.text(_t.title(nickname: 'qwerty56')), findsOneWidget);
  });

  testWidgets('without a screen the camera is the picture', (tester) async {
    // A phone player, or one whose screen is not shared yet.
    await _pump(
      tester,
      PlayerMediaOverlayView(
        nickname: 'qwerty56',
        media: (
          isCameraOn: true,
          isMicOn: true,
          isSpeaking: false,
          isScreenOn: false,
          isPrivate: false,
        ),
        video: const SizedBox.expand(key: Key('camera')),
        onClose: () {},
      ),
    );

    expect(
      tester.getSize(find.byKey(const Key('camera'))).width,
      greaterThan(300),
    );
    expect(find.text(_t.screenOn), findsNothing);
    expect(find.text(_t.cameraOn), findsOneWidget);
  });

  testWidgets('a player looking at the opponent can mute them from here', (
    tester,
  ) async {
    var toggles = 0;

    await _pump(
      tester,
      PlayerMediaOverlayView(
        nickname: 'qwerty56',
        media: (
          isCameraOn: true,
          isMicOn: true,
          isSpeaking: false,
          isScreenOn: false,
          isPrivate: false,
        ),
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
        media: (
          isCameraOn: true,
          isMicOn: true,
          isSpeaking: false,
          isScreenOn: false,
          isPrivate: false,
        ),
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
        media: (
          isCameraOn: true,
          isMicOn: true,
          isSpeaking: false,
          isScreenOn: false,
          isPrivate: false,
        ),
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
