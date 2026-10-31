import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/rec_mode_chip.dart';

final _t = AppLocale.en.buildSync().recording.videoPanel;

/// The wide bar's width, where every label fits.
const double _barWidth = 220;

/// What the compact info bar leaves the chip on a 390 px phone: `GlobalUiScale`
/// 1.2 takes the window down to 325 logical pixels first, and a variant icon,
/// two `Expanded` siblings, the flip and spectator buttons and the row's own
/// gaps split what is left (EG-683).
const double _phoneWidth = 103;

Future<void> _pump(
  WidgetTester tester,
  RecModeChip chip, {
  double width = _barWidth,
}) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        home: Scaffold(
          body: Center(
            child: SizedBox(width: width, child: chip),
          ),
        ),
      ),
    ),
  );
}

Color? _textColor(WidgetTester tester, String text) =>
    tester.widget<Text>(find.text(text)).style?.color;

double _centerX(WidgetTester tester, IconData icon) =>
    tester.getCenter(find.byIcon(icon)).dx;

Color? _iconColor(WidgetTester tester, IconData icon) =>
    tester.widget<Icon>(find.byIcon(icon)).color;

/// The distance between two neighbouring glyph centres: the glyph's own 14 px
/// plus whichever gap the chip chose for this width.
double _glyphPitch(WidgetTester tester) =>
    _centerX(tester, Icons.mic_none_outlined) -
    _centerX(tester, Icons.desktop_windows_outlined);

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

  testWidgets('at a phone\'s width the chip is its glyphs, and the colour '
      'carries the answer', (tester) async {
    // Nothing used to pump the chip narrower than the wide bar, so the width
    // ladder EG-568 gave it was never written down, and the browser was the
    // first thing to exercise it: a live phone test waited for the word "Off"
    // that this width drops on purpose. Here the colour is the statement and
    // the tooltip is the words (EG-683).
    await _pump(
      tester,
      const RecModeChip(isOn: false, isScreenCapable: true),
      width: _phoneWidth,
    );

    expect(find.text(_t.off), findsNothing);
    expect(find.text(_t.on), findsNothing);
    expect(_iconColor(tester, Icons.videocam_outlined), Palette.inkFaint);
    expect(_tooltip(tester), _t.offTitle);
    // The three glyphs close up rather than run into the right-hand lead.
    expect(_glyphPitch(tester), 14 + 3);
  });

  testWidgets('a recorded game at a phone\'s width keeps the news and drops '
      'the words', (tester) async {
    // Recording needs the room for two labels, which a phone has least of —
    // so both words go and the pulsing dot carries it, green glyphs behind.
    await _pump(
      tester,
      const RecModeChip(isOn: true, isScreenCapable: true, isLive: true),
      width: _phoneWidth,
    );

    expect(find.byType(PulsingDot), findsOneWidget);
    expect(find.text(_t.rec), findsNothing);
    expect(find.text(_t.on), findsNothing);
    expect(_iconColor(tester, Icons.videocam_outlined), Palette.green);
    expect(_tooltip(tester), _t.onTitle);
  });

  testWidgets('the wide bar keeps both words and spaces the glyphs out', (
    tester,
  ) async {
    await _pump(
      tester,
      const RecModeChip(isOn: true, isScreenCapable: true, isLive: true),
    );

    expect(find.text(_t.on), findsOneWidget);
    expect(find.text(_t.rec), findsOneWidget);
    expect(_glyphPitch(tester), 14 + 7);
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
