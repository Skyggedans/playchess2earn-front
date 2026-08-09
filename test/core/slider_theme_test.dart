import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

import 'contrast.dart';

/// The number a slider shows while you drag it.
///
/// The app draws it bare: `valueIndicatorColor` is transparent, so there is no
/// bubble behind the text and nothing to inherit a colour from. A
/// `valueIndicatorTextStyle` that omits `color` therefore falls back to black
/// and the value is drawn in dark ink on the navy — which is exactly what
/// happened to the tournament wizard's rating range. Same failure as
/// `textTheme.bodyLarge`; different slot.
///
/// Every case is a `testWidgets` even where nothing is pumped: building
/// [darkTheme] resolves a Google font, which needs the widget binding's HTTP
/// override to fall back offline instead of reaching for the network.
void main() {
  group('the global slider theme', () {
    testWidgets('names a colour for the value indicator', (tester) async {
      // A style with no colour is not a styling preference, it is black — and
      // black is unreadable here.
      expect(
        darkTheme.sliderTheme.valueIndicatorTextStyle?.color,
        isNotNull,
        reason:
            'valueIndicatorTextStyle has no colour, so Material will paint the '
            'value black — see sliderTheme in dark_theme.dart',
      );
    });

    testWidgets('draws the value legibly on the surfaces a slider sits on', (
      tester,
    ) async {
      final label = darkTheme.sliderTheme.valueIndicatorTextStyle!.color!;

      for (final background in [Palette.navy1, Palette.navy2]) {
        expect(
          contrast(label, background),
          greaterThanOrEqualTo(minimumLargeTextContrast),
          reason: 'the slider value $label is not readable on $background',
        );
      }
    });

    testWidgets('a range slider resolves its label style from the theme', (
      tester,
    ) async {
      // Reaching the style a real slider would paint with, rather than the
      // theme entry alone: the wizard passes `labels:` and gets whatever
      // Material resolved, and that is the thing that was wrong.
      await tester.pumpWidget(
        MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            backgroundColor: Palette.navy1,
            body: RangeSlider(
              values: const RangeValues(600, 2525),
              min: 600,
              max: 2800,
              divisions: 88,
              labels: const RangeLabels('600', '2525'),
              onChanged: (_) {},
            ),
          ),
        ),
      );

      final resolved = SliderTheme.of(
        tester.element(find.byType(RangeSlider)),
      ).valueIndicatorTextStyle;

      expect(resolved?.color, isNotNull);
      expect(
        contrast(resolved!.color!, Palette.navy1),
        greaterThanOrEqualTo(minimumLargeTextContrast),
      );
    });
  });
}
