import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_previews.dart';

/// The previews are the promise: what the launch page draws is what the lobby
/// and the event header will paint. So they must paint the same way.
const _accent = '#c9d645';

Future<void> _pump(WidgetTester tester, Widget child) async {
  await tester.pumpWidget(
    TranslationProvider(
      child: MaterialApp(
        theme: darkTheme,
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: AppLocaleUtils.supportedLocales,
        home: Scaffold(
          body: Align(
            alignment: .topLeft,
            child: SizedBox(width: 264, child: child),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

/// The one box the preview decorates with a gradient.
BoxDecoration _bandDecoration(WidgetTester tester, Type of) {
  final containers = tester
      .widgetList<Container>(
        find.descendant(of: find.byType(of), matching: find.byType(Container)),
      )
      .where((c) => (c.decoration as BoxDecoration?)?.gradient != null);

  expect(containers, hasLength(1));

  return containers.single.decoration! as BoxDecoration;
}

Color _textColor(WidgetTester tester, String text) =>
    tester.renderObject<RenderParagraph>(find.text(text)).text.style!.color!;

void main() {
  group('BrandHeaderBand', () {
    testWidgets('paints the hard-stop band in the accent', (tester) async {
      await _pump(
        tester,
        const BrandHeaderBand(name: 'Nordwing', accent: _accent),
      );

      final gradient =
          _bandDecoration(tester, BrandHeaderBand).gradient! as LinearGradient;

      expect(gradient.colors.first, accentOf(_accent));
      expect(gradient.colors.last, Palette.navy3);
      expect(gradient.stops!.skip(1), everyElement(0.63));
    });

    testWidgets('carries the wordmark and a sample title, no badge', (
      tester,
    ) async {
      await _pump(
        tester,
        const BrandHeaderBand(name: 'Nordwing', accent: _accent),
      );

      final tone = accentOf(_accent);

      expect(find.text('NORDWING'), findsOneWidget);
      expect(find.text('Scandinavian Defence Rapid'), findsOneWidget);
      expect(find.byType(Pill), findsNothing);
      expect(_textColor(tester, 'NORDWING'), onAccentDim(tone));
      expect(_textColor(tester, 'Scandinavian Defence Rapid'), onAccent(tone));
    });
  });

  group('BrandLobbyRow', () {
    testWidgets('the badge takes the accent, not the house gold', (
      tester,
    ) async {
      await _pump(
        tester,
        const BrandLobbyRow(name: 'Nordwing', accent: _accent),
      );

      final tone = accentOf(_accent);

      expect(_textColor(tester, 'Sponsored'), tone);
      expect(
        (tester
                    .widget<Container>(
                      find.descendant(
                        of: find.byType(Pill),
                        matching: find.byType(Container),
                      ),
                    )
                    .decoration!
                as BoxDecoration)
            .color,
        tone.withValues(alpha: 0.16),
      );
    });

    testWidgets('the badge reads in the off-white when the accent is a navy', (
      tester,
    ) async {
      await _pump(
        tester,
        const BrandLobbyRow(name: 'Nordwing', accent: '#1f3a8a'),
      );

      expect(_textColor(tester, 'Sponsored'), Palette.ink);
    });
  });
}
