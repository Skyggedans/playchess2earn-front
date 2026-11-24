import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/create_game/presentation/widgets/time_control_bits.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

import '../../support/pump_at.dart';

/// On a phone the `∞ No limit` box stood beside the timed card and was
/// stretched to its full height — a tall empty column that also took the
/// width the steppers needed, so minutes and seconds broke onto two lines
/// (EG-834). On a narrow form it is a short row above the card instead.
Future<void> _pump(WidgetTester tester, double area) => pumpAtArea(
  tester,
  area,
  TimeControlSection(game: Game.smartDefaults(), onGameUpdated: (_) {}),
  scope: (shell) => ProviderScope(child: shell),
  isScrollable: true,
);

void main() {
  testWidgets('on a phone No limit is a short full-width row above the card', (
    tester,
  ) async {
    await _pump(tester, 326);

    final box = tester.getSize(find.byType(NoLimitBox));
    final fields = find.byType(TextField);

    expect(box.height, lessThanOrEqualTo(48));
    expect(box.width, greaterThan(300));
    expect(
      tester.getRect(find.byType(NoLimitBox)).bottom,
      lessThan(tester.getRect(fields.first).top),
    );
    // With the width back, the two steppers share a line.
    expect(tester.getRect(fields.first).top, tester.getRect(fields.last).top);
  });

  testWidgets('on a wide form it is the same one-line row above the card', (
    tester,
  ) async {
    // "∞ No limit" reads on one line (EG-840), which a 58px column beside the
    // card cannot hold — so the row is the box at every width.
    await _pump(tester, 600);

    final box = tester.getRect(find.byType(NoLimitBox));

    expect(box.height, lessThanOrEqualTo(48));
    expect(
      box.bottom,
      lessThan(tester.getRect(find.byType(TextField).first).top),
    );
  });
}
