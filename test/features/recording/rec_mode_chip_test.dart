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

void main() {
  testWidgets('a recorded game reads On, in green', (tester) async {
    await _pump(tester, const RecModeChip(isOn: true));

    expect(_textColor(tester, _t.on), Palette.green);
    expect(find.text(_t.off), findsNothing);
  });

  testWidgets('the REC lead shows only while the game is being played', (
    tester,
  ) async {
    await _pump(tester, const RecModeChip(isOn: true, isLive: true));

    expect(find.text(_t.rec), findsOneWidget);

    await _pump(tester, const RecModeChip(isOn: true));

    expect(find.text(_t.rec), findsNothing);
  });

  testWidgets('a game nobody records reads Off, quietly', (tester) async {
    // The chip used to be left out altogether, so a player could not tell a
    // game that is not recorded from a bar that had not loaded.
    await _pump(tester, const RecModeChip(isOn: false));

    expect(_textColor(tester, _t.off), Palette.inkFaint);
    expect(find.text(_t.on), findsNothing);
    expect(find.text(_t.rec), findsNothing);
    expect(tester.widget<Tooltip>(find.byType(Tooltip)).message, _t.offTitle);
  });
}
