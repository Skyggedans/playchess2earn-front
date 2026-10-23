import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';

/// `.hp-toast` (`design/homepage.css:590-595`) is a card that hugs its own
/// sentence, centred over the page and floated 26px off the bottom. Ours was a
/// Material snack bar: the same colours and the same glyph tile, run edge to
/// edge along the bottom of the window instead.
const _screen = Size(900, 700);

Future<Rect> _showToast(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(_screen);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => AppSnack.of(context).confirm('Game created'),
              child: const Text('post'),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.tap(find.text('post'));

  // The frames the toast slides in on.
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));

  return tester.getRect(find.byType(AppSnackCard));
}

void main() {
  testWidgets('the toast is a card around its own sentence', (tester) async {
    final card = await _showToast(tester);

    expect(card.width, lessThan(_screen.width / 2));
  });

  testWidgets('centred over the page', (tester) async {
    final card = await _showToast(tester);

    expect(card.center.dx, moreOrLessEquals(_screen.width / 2, epsilon: 1));
  });

  testWidgets('and floated 26px off the bottom', (tester) async {
    final card = await _showToast(tester);

    expect(_screen.height - card.bottom, moreOrLessEquals(26, epsilon: 1));
  });

  testWidgets('it keeps the hairline border and the tinted surface', (
    tester,
  ) async {
    await _showToast(tester);

    final decoration =
        tester
                .widget<Container>(
                  find
                      .descendant(
                        of: find.byType(AppSnackCard),
                        matching: find.byType(Container),
                      )
                      .first,
                )
                .decoration
            as BoxDecoration;

    expect(decoration.color, Palette.navy3);
    expect(decoration.border, Border.all(color: Palette.lineStrong));
    expect(decoration.borderRadius, AppRadii.brLg);
  });
}
