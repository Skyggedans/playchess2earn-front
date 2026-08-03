import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_result_card.dart';

PuzzleSession _session({
  required PuzzleMode mode,
  required double stake,
  required PuzzlePlayerOutcome outcome,
  required double payout,
  int solved = 7,
  int score = 12,
  int? place,
}) => PuzzleSession(
  id: 'abc123',
  mode: mode,
  status: .settled,
  stake: stake,
  pot: stake * 2,
  seats: 1,
  serverNow: DateTime(2026, 8),
  players: [
    PuzzlePlayer(
      nickname: 'winged004',
      score: score,
      solved: solved,
      misses: 0,
      combo: 0,
      outcome: outcome,
      payout: payout,
      isYou: true,
      place: place,
    ),
  ],
);

Future<void> _pump(WidgetTester tester, PuzzleSession session) async {
  tester.view.physicalSize = const Size(900, 1400);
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
              child: PuzzleResultCard(
                session: session,
                onBackToLobby: () {},
                onPlayAgain: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a won staked session shows the net gain, not the gross pot', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .won, payout: 24),
    );

    expect(find.text('You won!'), findsOneWidget);
    expect(find.text('+'), findsOneWidget);
    expect(find.text('14'), findsOneWidget);
  });

  testWidgets('a lost staked session shows the stake going out', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .lost, payout: 0),
    );

    expect(find.text('No payout'), findsOneWidget);
    expect(find.text('−'), findsOneWidget);
    expect(find.text('10'), findsOneWidget);
  });

  testWidgets('a free session shows no payout box at all', (tester) async {
    // There is no money to report, and a zero would read as a loss.
    await _pump(
      tester,
      _session(mode: .free, stake: 0, outcome: .won, payout: 0, solved: 1),
    );

    expect(find.text('Nice solve!'), findsOneWidget);
    expect(find.text('+'), findsNothing);
    expect(find.text('−'), findsNothing);
  });

  testWidgets('a ranked field reports where the player placed', (tester) async {
    await _pump(
      tester,
      _session(mode: .race, stake: 10, outcome: .placed, payout: 27, place: 2),
    );

    expect(find.text('Placed'), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('the solve counters come straight off the player row', (
    tester,
  ) async {
    await _pump(
      tester,
      _session(mode: .rush, stake: 10, outcome: .cashedOut, payout: 24),
    );

    expect(find.text('7'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
  });
}
