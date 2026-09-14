import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/shared/domain/time_control_presets.dart';

import '../../support/pump_at.dart';

/// The create-game form's preset chips.
///
/// The form reads the same list the tournament wizard groups by speed, so a
/// preset added for the wizard (3+0, 30+20) is a chip here too. These pin
/// that every entry of the shared list is offered, and that the new ones
/// round-trip into the draft exactly like the six that were always there.

/// Mounts the section over a mutable draft and hands back a reader for it.
Future<Game Function()> _pump(WidgetTester tester) async {
  var game = Game.defaults().copyWith(
    time: const Duration(minutes: 10),
    timeIncrement: Duration.zero,
    timeLimit: .unlimited,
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
  testWidgets('every shared preset is a chip', (tester) async {
    await _pump(tester);

    for (final (minutes, seconds) in popularTimeControls) {
      expect(
        find.text('$minutes+$seconds'),
        findsOneWidget,
        reason: '$minutes+$seconds is missing',
      );
    }

    expect(find.text('30+20'), findsOneWidget);
    expect(find.text('2+1'), findsOneWidget);
  });

  testWidgets('a new preset writes the draft and switches the clock on', (
    tester,
  ) async {
    final read = await _pump(tester);

    await tester.tap(find.text('30+20'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(read().time, const Duration(minutes: 30));
    expect(read().timeIncrement, const Duration(seconds: 20));
    expect(read().timeLimit, GameTimeLimit.limited);

    await tester.tap(find.text('2+1'));
    await tester.pump(const Duration(milliseconds: 100));

    expect(read().time, const Duration(minutes: 2));
    expect(read().timeIncrement, const Duration(seconds: 1));
  });
}
