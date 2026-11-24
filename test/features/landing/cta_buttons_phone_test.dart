import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';

import '../../support/pump_at.dart';

/// On a phone the two hero buttons wrapped onto two lines, each centred on
/// its own width — a short gold button over a wider ghost one, neither lined
/// up with the copy above (EG-834). Stacked, they are one width.
Future<void> _pump(WidgetTester tester, double area) => pumpAtArea(
  tester,
  area,
  LandingCtaButtons(
    startLabel: 'Start playing',
    watchLabel: 'Watch a game',
    onStart: () {},
    onWatch: () {},
  ),
);

void main() {
  testWidgets('stacked on a phone, the two buttons are one full width', (
    tester,
  ) async {
    await _pump(tester, 300);

    final start = tester.getRect(find.byType(GoldButton));
    final watch = tester.getRect(find.byType(GhostButton));

    expect(start.width, watch.width);
    expect(start.left, watch.left);
    expect(start.width, greaterThan(280));
    expect(watch.top, greaterThan(start.bottom));
  });

  testWidgets('side by side when there is room', (tester) async {
    await _pump(tester, 800);

    expect(
      tester.getRect(find.byType(GoldButton)).top,
      tester.getRect(find.byType(GhostButton)).top,
    );
  });
}
