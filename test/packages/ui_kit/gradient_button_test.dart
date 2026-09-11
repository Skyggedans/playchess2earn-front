import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';

const _gradient = LinearGradient(
  colors: [Color(0xFF46D07A), Color(0xFF2FA971)],
);

Future<void> _pump(WidgetTester tester, Widget child) async {
  tester.view.physicalSize = const Size(800, 600);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Align(alignment: .topLeft, child: child),
      ),
    ),
  );
}

/// The first geometry test the kit has had: a button that promises a minimum
/// height has to keep it, whatever the label measures.
void main() {
  testWidgets('a minHeight is a floor, not a suggestion', (tester) async {
    await _pump(
      tester,
      GradientButton(
        onPressed: () {},
        gradient: _gradient,
        foreground: const Color(0xFF06250F),
        minHeight: 44,
        child: const Text('Join · 5'),
      ),
    );

    expect(
      tester.getSize(find.byType(GradientButton)).height,
      greaterThanOrEqualTo(44),
    );
  });

  testWidgets('and without one the label sets the height', (tester) async {
    await _pump(
      tester,
      GradientButton(
        onPressed: () {},
        gradient: _gradient,
        foreground: const Color(0xFF06250F),
        child: const Text('Join · 5'),
      ),
    );

    expect(tester.getSize(find.byType(GradientButton)).height, lessThan(44));
  });

  testWidgets('a non-expanding button keeps its natural width', (tester) async {
    // The floor is implemented with an Align inside the box; a bare Align
    // would take all the width it is offered, which is what `widthFactor`
    // is there to stop.
    await _pump(
      tester,
      GradientButton(
        onPressed: () {},
        gradient: _gradient,
        foreground: const Color(0xFF06250F),
        minHeight: 44,
        child: const Text('Join · 5'),
      ),
    );

    expect(tester.getSize(find.byType(GradientButton)).width, lessThan(200));
  });

  testWidgets('the label sits centred inside the floor', (tester) async {
    await _pump(
      tester,
      GradientButton(
        onPressed: () {},
        gradient: _gradient,
        foreground: const Color(0xFF06250F),
        minHeight: 60,
        child: const Text('Join · 5'),
      ),
    );

    final button = tester.getRect(find.byType(GradientButton));
    final label = tester.getRect(find.text('Join · 5'));

    expect(label.center.dy, closeTo(button.center.dy, 1));
  });

  testWidgets('it paints the gradient it was given', (tester) async {
    await _pump(
      tester,
      GradientButton(
        onPressed: () {},
        gradient: _gradient,
        foreground: const Color(0xFF06250F),
        child: const Text('Join · 5'),
      ),
    );

    final painted = tester
        .widgetList<Container>(
          find.descendant(
            of: find.byType(GradientButton),
            matching: find.byType(Container),
          ),
        )
        .map((c) => c.decoration)
        .whereType<BoxDecoration>()
        .single;

    expect(painted.gradient, _gradient);
    expect(painted.boxShadow, isNull);
  });
}
