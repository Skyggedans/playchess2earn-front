import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/rec_mode_chip.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

Future<void> _pump(WidgetTester tester, RecModeChip chip) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: Center(child: SizedBox(width: 220, child: chip)),
        ),
      ),
    ),
  );
}

Color? _textColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

double _centerX(WidgetTester tester, IconData icon) =>
    tester.getCenter(find.byIcon(icon)).dx;

String? _tooltip(WidgetTester tester) =>
    tester.widget<Tooltip>(find.byType(Tooltip)).message;

void main() {
  testWidgets('a recorded game reads On, in green', (tester) async {
    await _pump(tester, const RecModeChip(isOn: true, isScreenCapable: true));

    expect(_textColor(tester, _t.on), Palette.green);
    expect(find.text(_t.off), findsNothing);
  });

  testWidgets('the REC lead shows only while the game is being played', (
    tester,
  ) async {
    await _pump(
      tester,
      const RecModeChip(isOn: true, isScreenCapable: true, isLive: true),
    );

    expect(find.text(_t.rec), findsOneWidget);

    await _pump(tester, const RecModeChip(isOn: true, isScreenCapable: true));

    expect(find.text(_t.rec), findsNothing);
  });

  testWidgets('a game nobody records reads Off, quietly', (tester) async {
    // The chip used to be left out altogether, so a player could not tell a
    // game that is not recorded from a bar that had not loaded.
    await _pump(tester, const RecModeChip(isOn: false, isScreenCapable: true));

    expect(_textColor(tester, _t.off), Palette.inkFaint);
    expect(find.text(_t.on), findsNothing);
    expect(find.text(_t.rec), findsNothing);
    expect(_tooltip(tester), _t.offTitle);
  });

  testWidgets(
    'a recorded game shows screen, microphone and camera, in that order',
    (tester) async {
      // The mockup's RecMode (`panels.jsx`): a Full game captures the screen
      // as well, and the chip is where a player sees that it does.
      await _pump(tester, const RecModeChip(isOn: true, isScreenCapable: true));

      expect(find.byIcon(Icons.desktop_windows_outlined), findsOneWidget);
      expect(find.byIcon(Icons.mic_none_outlined), findsOneWidget);
      expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
      expect(
        _centerX(tester, Icons.desktop_windows_outlined),
        lessThan(_centerX(tester, Icons.mic_none_outlined)),
      );
      expect(
        _centerX(tester, Icons.mic_none_outlined),
        lessThan(_centerX(tester, Icons.videocam_outlined)),
      );
    },
  );

  testWidgets(
    'a device that cannot share a screen shows microphone and camera only',
    (tester) async {
      // A phone browser has no screen to share, so a Full game there captures
      // two channels, and the chip must not claim a third.
      await _pump(
        tester,
        const RecModeChip(isOn: true, isScreenCapable: false),
      );

      expect(find.byIcon(Icons.desktop_windows_outlined), findsNothing);
      expect(find.byIcon(Icons.mic_none_outlined), findsOneWidget);
      expect(find.byIcon(Icons.videocam_outlined), findsOneWidget);
      expect(_tooltip(tester), _t.onTitleNoScreen);
    },
  );

  testWidgets('a recorded game says what it captures', (tester) async {
    await _pump(tester, const RecModeChip(isOn: true, isScreenCapable: true));

    expect(_tooltip(tester), _t.onTitle);
  });
}
