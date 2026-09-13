import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// WCAG 2 contrast: the lighter luminance over the darker, each lifted by
/// 0.05. Written out here rather than borrowed from the widget so the test
/// cannot agree with a wrong formula.
double _contrast(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();
  final lighter = la > lb ? la : lb;
  final darker = la > lb ? lb : la;

  return (lighter + 0.05) / (darker + 0.05);
}

Future<void> _pump(WidgetTester tester, String? accent) async {
  // `BrandLogo` reads no translation and no provider: a themed scaffold is
  // the whole stage.
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(
        body: Center(
          child: BrandLogo(name: 'Nordwing', accent: accent, size: 44),
        ),
      ),
    ),
  );
}

void main() {
  // Lime sits above `onAccent`'s luminance split, the house gold just under
  // it, and the navy far below — the three cases the letter must read in.
  for (final (label, accent) in const <(String, String?)>[
    ('a light lime', '#C9D645'),
    ('the default gold', null),
    ('a dark navy', '#16204E'),
  ]) {
    testWidgets('the initial reads on its own box for $label', (tester) async {
      await _pump(tester, accent);

      final box = tester
          .widget<ColoredBox>(
            find.descendant(
              of: find.byType(BrandLogo),
              matching: find.byType(ColoredBox),
            ),
          )
          .color;

      final letter = tester.widget<Text>(find.text('N')).style!.color!;

      expect(box.a, 1.0, reason: 'the box is opaque, whatever sits behind it');
      expect(
        _contrast(box, letter),
        greaterThanOrEqualTo(4.5),
        reason: 'the letter must meet WCAG AA on its own box',
      );
    });
  }
}
