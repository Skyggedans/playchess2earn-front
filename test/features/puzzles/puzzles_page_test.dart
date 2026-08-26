import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzles_page.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_mode_card.dart';

PuzzleModeInfo _mode(
  PuzzleMode key, {
  required bool isAvailable,
  List<double> stakes = const [5, 10, 25],
}) => PuzzleModeInfo(
  key: key,
  seats: 1,
  stakes: key == PuzzleMode.free ? const [] : stakes,
  rakeBps: 800,
  isAvailable: isAvailable,
);

PuzzleHub _hub({bool isPaidEnabled = false, bool isFreeAvailable = true}) =>
    PuzzleHub(
      rating: 1486,
      dayStreak: 12,
      earned7d: 184,
      isFreeAvailable: isFreeAvailable,
      modes: [
        _mode(PuzzleMode.free, isAvailable: true),
        _mode(PuzzleMode.rush, isAvailable: isPaidEnabled),
        _mode(PuzzleMode.duel, isAvailable: isPaidEnabled),
        _mode(PuzzleMode.race, isAvailable: isPaidEnabled),
        _mode(PuzzleMode.tournament, isAvailable: isPaidEnabled),
      ],
      stats: const PuzzleStats(
        rating: 1486,
        solved: 4127,
        winRatePercent: 63,
        dayStreak: 12,
        bestStreak: 31,
        netEarned: 642,
      ),
      leaderboard: const PuzzleLeaderboard(
        top: [
          PuzzleLeaderboardRow(
            rank: 1,
            nickname: 'kingslayer_x',
            solved: 8421,
            earned: 12640,
          ),
        ],
        you: PuzzleLeaderboardRow(
          rank: 24,
          nickname: 'winged004',
          solved: 4127,
          earned: 642,
        ),
      ),
    );

Future<void> _pump(WidgetTester tester, PuzzleHub hub) async {
  tester.view.physicalSize = const Size(1400, 2400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [puzzleHubProvider.overrideWith((ref) async => hub)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: PuzzlesPage()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the hub shows every arena from the mockup', (tester) async {
    await _pump(tester, _hub(isPaidEnabled: true));

    expect(find.text('Rush Bet'), findsOneWidget);
    expect(find.text('Puzzle Duel'), findsOneWidget);
    expect(find.text('Puzzle Race'), findsOneWidget);
    expect(find.text('Puzzle Tournament'), findsOneWidget);
  });

  testWidgets('and does not repeat the free puzzle it already offers', (
    tester,
  ) async {
    // The free mode comes down the wire like any other, but the masthead card
    // is where it lives — a fifth tile would offer the same thing twice and
    // make the section's own "4 ways to earn" a lie.
    await _pump(tester, _hub(isPaidEnabled: true));

    expect(find.text('Free puzzle'), findsNothing);
    expect(find.text('4 ways to earn'), findsOneWidget);
    expect(find.byType(PuzzleModeCard), findsNWidgets(4));
  });

  testWidgets('the arenas run in the design\'s order, not the enum\'s', (
    tester,
  ) async {
    await _pump(tester, _hub(isPaidEnabled: true));

    final names = tester
        .widgetList<PuzzleModeCard>(find.byType(PuzzleModeCard))
        .map((card) => (card.key! as ValueKey<PuzzleMode>).value)
        .toList();

    expect(names, [
      PuzzleMode.duel,
      PuzzleMode.tournament,
      PuzzleMode.rush,
      PuzzleMode.race,
    ]);
  });

  testWidgets('a mode the server has not enabled reads as Soon, not Play', (
    tester,
  ) async {
    // Availability is the server's call — a staked mode needs both the product
    // switch and money enforcement, and the client must never assume.
    await _pump(tester, _hub());

    expect(find.text('SOON'), findsNWidgets(4));
    // Nothing staked is playable, so no tile offers the call to action — the
    // free puzzle's own button lives in the masthead, not here.
    expect(find.text('Play'), findsNothing);
  });

  testWidgets('the hero reports rating, streak and what the week paid', (
    tester,
  ) async {
    await _pump(tester, _hub());

    expect(find.text('1486'), findsWidgets);
    expect(find.text('12🔥'), findsOneWidget);
    expect(find.text('184'), findsOneWidget);
  });

  testWidgets('the free card offers today’s puzzle while it is unclaimed', (
    tester,
  ) async {
    await _pump(tester, _hub());

    expect(find.text('Solve free puzzle'), findsOneWidget);
    expect(find.textContaining('Solved today'), findsNothing);
  });

  testWidgets('once today’s free puzzle is taken the card says so', (
    tester,
  ) async {
    await _pump(tester, _hub(isFreeAvailable: false));

    expect(find.textContaining('Solved today'), findsOneWidget);
    // Still playable — the streak is already safe, the copy just stops
    // promising something it no longer gives.
    expect(find.text('Solve another'), findsOneWidget);
  });

  testWidgets('the stats block and the leaderboard render the viewer’s row', (
    tester,
  ) async {
    await _pump(tester, _hub());

    expect(find.text('4127'), findsOneWidget);
    expect(find.text('63%'), findsOneWidget);
    expect(find.text('31'), findsOneWidget);
    expect(find.text('kingslayer_x'), findsOneWidget);
    expect(find.text('You'), findsOneWidget);
  });
}
