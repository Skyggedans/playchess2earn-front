import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/sponsor/domain/brand_accents.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/accent_swatch_row.dart';

/// The design's four accents as a row of swatches: one per preset, the one in
/// force ringed in ink, and a row the viewer may not touch still showing which
/// accent the brand wears.
Future<void> _pump(
  WidgetTester tester, {
  String? selected,
  bool isEnabled = true,
  ValueChanged<String>? onPick,
}) async {
  // The row reads no translation and no provider: a themed scaffold is the
  // whole stage.
  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(
        body: Center(
          child: AccentSwatchRow(
            selected: selected,
            isEnabled: isEnabled,
            onPick: onPick ?? (_) {},
          ),
        ),
      ),
    ),
  );
}

BoxDecoration _box(WidgetTester tester, String hex) {
  final container = tester.widget<Container>(
    find.descendant(
      of: find.byKey(ValueKey(hex)),
      matching: find.byType(Container),
    ),
  );

  return container.decoration! as BoxDecoration;
}

void main() {
  testWidgets('one swatch per preset, painted in it', (tester) async {
    await _pump(tester);

    expect(brandAccentPresets, hasLength(4));

    for (final hex in brandAccentPresets) {
      final swatch = find.byKey(ValueKey(hex));

      expect(swatch, findsOneWidget, reason: '$hex is missing');
      expect(_box(tester, hex).color, accentOf(hex));
      expect(tester.getSize(swatch), const Size(22, 22));
    }
  });

  testWidgets('the selected swatch wears the ink ring, the others none', (
    tester,
  ) async {
    await _pump(tester, selected: '#5b6cf0');

    final ring = _box(tester, '#5b6cf0').border!.top;

    expect(ring.width, 2);
    expect(ring.color, Palette.ink);

    for (final hex in brandAccentPresets.where((hex) => hex != '#5b6cf0')) {
      expect(_box(tester, hex).border, isNull, reason: '$hex is ringed');
    }
  });

  testWidgets('the ring follows the hex whatever its case', (tester) async {
    // The kit lowercases on save; a draft may still carry what was typed.
    await _pump(tester, selected: '#C9D645');

    expect(_box(tester, '#c9d645').border!.top.width, 2);
  });

  testWidgets('a pick reports the preset hex', (tester) async {
    String? picked;

    await _pump(tester, onPick: (hex) => picked = hex);

    await tester.tap(find.byKey(const ValueKey('#38cc5d')));
    await tester.pump();

    expect(picked, '#38cc5d');
  });

  testWidgets('disabled, the row is dimmed and a tap does nothing', (
    tester,
  ) async {
    var picks = 0;

    await _pump(
      tester,
      selected: '#c9d645',
      isEnabled: false,
      onPick: (_) => picks++,
    );

    await tester.tap(find.byKey(const ValueKey('#38cc5d')));
    await tester.pump();

    expect(picks, 0);
    expect(tester.widget<Opacity>(find.byType(Opacity)).opacity, 0.5);

    // Inert, not blank: it still says which accent is in force.
    expect(_box(tester, '#c9d645').border!.top.width, 2);
  });
}
