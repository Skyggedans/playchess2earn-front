import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';

import '../../support/pump_at.dart';

/// The base+increment row sits inside a [Wrap], and a Wrap hands its children
/// UNBOUNDED width. A child wider than the Wrap therefore does not overflow —
/// nothing is thrown, `takeException` stays null, and the row simply paints
/// past the card's border. It also still ends inside the viewport, so a test
/// that measures against the screen sees nothing wrong either.
///
/// What has to hold is the Wrap's own edge. Giving the number a fixed-width box
/// instead of an intrinsic one broke exactly this, on a 390 phone, with every
/// other test green.
Future<void> _pump(WidgetTester tester, double area) => pumpAtArea(
  tester,
  area,
  TimeControlSection(
    game: Game.defaults().copyWith(
      time: const Duration(minutes: 3),
      timeIncrement: const Duration(seconds: 2),
      timeLimit: GameTimeLimit.limited,
    ),
    onGameUpdated: (_) {},
  ),
  scope: (shell) => ProviderScope(child: shell),
  isScrollable: true,
);

/// The Wrap that actually holds the steppers.
Finder _stepperWrap() => find.ancestor(
  of: find.byType(TextField).first,
  matching: find.byType(Wrap),
);

void main() {
  for (final area in [326.0, 300.0, 600.0]) {
    testWidgets('the steppers stay inside their row at ${area.toInt()}px', (
      tester,
    ) async {
      await _pump(tester, area);

      final wrap = tester.getRect(_stepperWrap().first);
      final fields = find.byType(TextField);

      expect(fields, findsNWidgets(2));

      for (final i in [0, 1]) {
        expect(
          tester.getRect(fields.at(i)).right,
          lessThanOrEqualTo(wrap.right),
          reason: 'stepper $i paints past the row at $area',
        );
      }
    });
  }

  testWidgets('a three-digit base still fits', (tester) async {
    await _pump(tester, 326);

    await tester.enterText(find.byType(TextField).first, '180');
    await tester.pump();

    expect(
      tester.getRect(find.byType(TextField).last).right,
      lessThanOrEqualTo(tester.getRect(_stepperWrap().first).right),
    );
  });
}
