import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/rails/rush_rail.dart';

PuzzleSession _session({
  int solved = 0,
  int misses = 0,
  int combo = 0,
  int score = 0,
}) {
  final now = DateTime(2026, 8, 1, 10);

  return PuzzleSession(
    id: 'abc123',
    mode: .rush,
    status: .running,
    stake: 10,
    pot: 24,
    seats: 1,
    targetSolves: 10,
    maxMisses: 3,
    serverNow: now,
    deadlineAt: now.add(const Duration(seconds: 95)),
    players: [
      PuzzlePlayer(
        nickname: 'winged004',
        score: score,
        solved: solved,
        misses: misses,
        combo: combo,
        outcome: .pending,
        payout: 0,
        isYou: true,
      ),
    ],
  );
}

Future<void> _pump(
  WidgetTester tester,
  PuzzleSession session, {
  VoidCallback? onCashOut,
}) async {
  tester.view.physicalSize = const Size(700, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: RushRail(
                session: session,
                isBusy: false,
                onCashOut: onCashOut ?? () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('hearts show the lives the server says are left', (tester) async {
    await _pump(tester, _session(misses: 2));

    expect(tester.widgetList<Icon>(find.byIcon(Icons.favorite)).length, 1);
    expect(
      tester.widgetList<Icon>(find.byIcon(Icons.favorite_border)).length,
      2,
    );
  });

  testWidgets('the score and solve count come off the player row', (
    tester,
  ) async {
    await _pump(tester, _session(score: 17, solved: 6));

    expect(find.text('17'), findsOneWidget);
    expect(find.textContaining('6 solved'), findsOneWidget);
  });

  testWidgets('a combo only shows once it is actually a combo', (tester) async {
    await _pump(tester, _session(combo: 1));

    expect(find.textContaining('combo'), findsNothing);

    // The chip names the multiplier the next solve is scored at, the
    // server's `1 + min(combo, maxComboBonus)`, not the length of the streak:
    // on a three-solve streak the next solve is worth four times the base.
    await _pump(tester, _session(combo: 3));

    expect(find.textContaining('×4 combo'), findsOneWidget);

    // And it stops where the server's bonus does.
    await _pump(tester, _session(combo: 9));

    expect(find.textContaining('×5 combo'), findsOneWidget);
  });

  testWidgets('cash out is refused below the target', (tester) async {
    // Cashing out early would turn a bet against a target into a bet with no
    // downside; the server refuses it too.
    var wasTapped = false;

    await _pump(tester, _session(solved: 4), onCashOut: () => wasTapped = true);

    await tester.tap(find.textContaining('Collect'));
    await tester.pump();

    expect(wasTapped, isFalse);
    expect(find.textContaining('Reach the target'), findsOneWidget);
  });

  testWidgets('cash out unlocks exactly at the target', (tester) async {
    var wasTapped = false;

    await _pump(
      tester,
      _session(solved: 10),
      onCashOut: () => wasTapped = true,
    );

    expect(find.textContaining('Target reached'), findsOneWidget);

    await tester.tap(find.textContaining('Collect'));
    await tester.pump();

    expect(wasTapped, isTrue);
  });

  testWidgets('the clock counts down from the server deadline', (tester) async {
    // 95 seconds, measured against the serverNow it arrived with rather than
    // this device's clock.
    await _pump(tester, _session());

    expect(find.text('1:35'), findsOneWidget);
  });

  testWidgets('the goal line names the multiple the target pays', (
    tester,
  ) async {
    await _pump(tester, _session(solved: 4));

    expect(find.text('(2.4×)'), findsOneWidget);
  });

  testWidgets('the score and the goal bar wear the mode accent, not gold', (
    tester,
  ) async {
    await _pump(tester, _session(score: 17, solved: 4));

    final score = tester.widget<Text>(find.text('17'));
    final bar = tester.widget<LinearProgressIndicator>(
      find.byType(LinearProgressIndicator),
    );

    expect(score.style?.color, PuzzleMode.rush.accent);
    expect(
      (bar.valueColor! as AlwaysStoppedAnimation<Color?>).value,
      PuzzleMode.rush.accent,
    );
  });
}
