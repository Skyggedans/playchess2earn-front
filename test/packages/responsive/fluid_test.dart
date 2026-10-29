import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';

/// Pumps [child] at [width] and hands back the style it resolved.
Future<TextStyle> _styleAt(
  WidgetTester tester,
  double width,
  TextStyle Function(BuildContext context) build,
) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  late TextStyle resolved;

  await tester.pumpWidget(
    MaterialApp(
      home: Builder(
        builder: (context) {
          resolved = build(context);

          return const SizedBox.shrink();
        },
      ),
    ),
  );

  return resolved;
}

void main() {
  group('FontRamp', () {
    test('holds its floor below the viewport where the ramp starts', () {
      const ramp = FontRamp(min: 28, vw: 3.6, max: 44);

      expect(ramp.sizeFor(390), 28);
    });

    test('tracks the viewport between the floor and the ceiling', () {
      const ramp = FontRamp(min: 28, vw: 3.6, max: 44);

      expect(ramp.sizeFor(1000), closeTo(36, 0.001));
    });

    test('holds its ceiling once the viewport outruns the ramp', () {
      const ramp = FontRamp(min: 28, vw: 3.6, max: 44);

      expect(ramp.sizeFor(1440), 44);
    });
  });

  group('ResponsiveTextStyle.ramped', () {
    testWidgets('takes the narrower ramp at the rung itself', (tester) async {
      final style = await _styleAt(
        tester,
        Breakpoints.phone,
        (context) => const TextStyle().ramped(
          context,
          const FontRamp(min: 30, vw: 3.4, max: 42),
          at: Breakpoints.phone,
          narrower: const FontRamp(min: 25, vw: 7.5, max: 33),
        ),
      );

      // The rung is a logical width: 600 * 7.5% = 45, clamped to the narrow
      // ramp's 33 — the wide ramp would have given its floor of 30 here, so
      // the swap is what the number proves.
      expect(style.fontSize, 33);
    });

    testWidgets('takes the wide ramp one pixel above the rung', (tester) async {
      final style = await _styleAt(
        tester,
        Breakpoints.phone + 1,
        (context) => const TextStyle().ramped(
          context,
          const FontRamp(min: 30, vw: 3.4, max: 42),
          at: Breakpoints.phone,
          narrower: const FontRamp(min: 25, vw: 7.5, max: 33),
        ),
      );

      expect(style.fontSize, 30);
    });

    testWidgets('ignores a narrower ramp that was not given', (tester) async {
      final style = await _styleAt(
        tester,
        390,
        (context) => const TextStyle().ramped(
          context,
          const FontRamp(min: 30, vw: 3.4, max: 42),
        ),
      );

      expect(style.fontSize, 30);
    });
  });

  group('ResponsiveTextStyle.sizedAt', () {
    testWidgets('steps down at the rung, inclusive', (tester) async {
      final style = await _styleAt(
        tester,
        Breakpoints.phone,
        (context) => const TextStyle(
          fontSize: 24,
        ).sizedAt(context, at: Breakpoints.phone, narrow: 21),
      );

      expect(style.fontSize, 21);
    });

    testWidgets('keeps the token one pixel above the rung', (tester) async {
      final style = await _styleAt(
        tester,
        Breakpoints.phone + 1,
        (context) => const TextStyle(
          fontSize: 24,
        ).sizedAt(context, at: Breakpoints.phone, narrow: 21),
      );

      expect(style.fontSize, 24);
    });
  });
}
