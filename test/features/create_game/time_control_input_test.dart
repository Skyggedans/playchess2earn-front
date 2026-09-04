import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';

import '../../support/pump_at.dart';

/// The steppers alone made 30 minutes twenty taps away from 10. The mockup has
/// a typed field beside them; these pin that it clamps rather than trusts, and
/// that the two controls stay the same value.
/// Mounts the section over a mutable draft and hands back a reader for it.
Future<Game Function()> _pump(WidgetTester tester) async {
  var game = Game.defaults().copyWith(
    time: const Duration(minutes: 10),
    timeIncrement: Duration.zero,
    timeLimit: .limited,
  );

  await pumpAtWidth(
    tester,
    600,
    StatefulBuilder(
      builder: (context, setState) => SingleChildScrollView(
        child: TimeControlSection(
          game: game,
          onGameUpdated: (next) => setState(() => game = next),
        ),
      ),
    ),
    scope: (shell) => ProviderScope(child: shell),
  );

  return () => game;
}

void main() {
  testWidgets('a typed number over the ceiling is clamped, not accepted', (
    tester,
  ) async {
    final read = await _pump(tester);

    final field = find.byType(TextField).first;

    await tester.tap(field);
    await tester.pump();

    await tester.enterText(field, '250');
    await tester.testTextInput.receiveAction(.done);
    await tester.pump(const Duration(milliseconds: 100));

    expect(read().time, const Duration(minutes: 180));
  });

  testWidgets('a typed number inside the range is taken as it is', (
    tester,
  ) async {
    final read = await _pump(tester);

    final field = find.byType(TextField).first;

    await tester.tap(field);
    await tester.pump();

    await tester.enterText(field, '25');
    await tester.testTextInput.receiveAction(.done);
    await tester.pump(const Duration(milliseconds: 100));

    expect(read().time, const Duration(minutes: 25));
  });

  testWidgets('letters never reach the field at all', (tester) async {
    final read = await _pump(tester);

    final field = find.byType(TextField).first;

    await tester.tap(field);
    await tester.pump();

    await tester.enterText(field, 'abc');
    await tester.testTextInput.receiveAction(.done);
    await tester.pump(const Duration(milliseconds: 100));

    // The formatter drops them, so the field falls back to what it had.
    expect(read().time, const Duration(minutes: 10));
  });

  testWidgets('the steppers still move the same value', (tester) async {
    final read = await _pump(tester);

    await tester.tap(find.text('+').first);
    await tester.pump(const Duration(milliseconds: 100));

    expect(read().time, const Duration(minutes: 11));
    expect(find.text('11'), findsOneWidget);
  });
}
