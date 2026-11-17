import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      theme: darkTheme,
      home: Scaffold(
        body: Align(
          alignment: .topLeft,
          child: SizedBox(width: 400, child: child),
        ),
      ),
    ),
  );
}

/// A full-width button handed its child the whole width, so a 16×16 spinner
/// was painted as a flat ellipse across the Sign in button (EG-758).
void main() {
  testWidgets('an expanded button keeps a square child square', (tester) async {
    const marker = Key('square');

    await _pump(
      tester,
      GoldButton(
        onPressed: () {},
        expand: true,
        child: const SizedBox.square(key: marker, dimension: 16),
      ),
    );

    expect(tester.getSize(find.byKey(marker)), const Size(16, 16));
  });

  testWidgets(
    'a busy button draws a square spinner, stays at full strength, keeps its '
    'size and ignores taps',
    (tester) async {
      var taps = 0;

      await _pump(
        tester,
        GoldButton(
          onPressed: () => taps++,
          expand: true,
          child: const Text('Sign in'),
        ),
      );

      final idle = tester.getSize(find.byType(GoldButton));

      await _pump(
        tester,
        GoldButton(
          onPressed: () => taps++,
          expand: true,
          isBusy: true,
          child: const Text('Sign in'),
        ),
      );

      final spinner = find.byType(CircularProgressIndicator);

      expect(spinner, findsOneWidget);

      final size = tester.getSize(spinner);

      expect(size.width, size.height);
      expect(size.width, lessThanOrEqualTo(20));
      expect(tester.getSize(find.byType(GoldButton)), idle);

      final opacities = tester
          .widgetList<Opacity>(
            find.ancestor(of: spinner, matching: find.byType(Opacity)),
          )
          .map((o) => o.opacity);

      expect(opacities.every((o) => o == 1), isTrue);

      await tester.tap(find.byType(GoldButton));
      await tester.pump(const Duration(milliseconds: 200));

      expect(taps, 0);
    },
  );
}
