import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzles_page.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_mode_card.dart';

import '../../support/pump_at.dart';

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

/// Pumps the hub at a **window** width, scaled the way the app is — so 1440
/// here is the mockup's 1440, and `HubFrame` sees it as 1200 logical.
Future<void> _pump(WidgetTester tester, PuzzleHub hub, {double width = 1400}) =>
    pumpAtWidth(
      tester,
      width,
      const PuzzlesPage(),
      height: 2400,
      settle: const Duration(milliseconds: 200),
      scope: (shell) => ProviderScope(
        retry: (_, _) => null,
        overrides: [puzzleHubProvider.overrideWith((ref) async => hub)],
        child: shell,
      ),
    );

double? _headlineSize(WidgetTester tester) =>
    tester.widget<Text>(find.textContaining('Solve sharp')).style?.fontSize;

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

  testWidgets('a real 1440 window keeps the frame\'s 54', (tester) async {
    // `.fx-desktop h1` is 54 and `.fx-mobile h1` is 36 — rules of the frame,
    // not of the hero's own column. Under the app's 1.2 scale the hero shares
    // its row with the free card and is narrower than the phone rung on every
    // desktop window from 1229 to 1483 real px, so a decision taken from the
    // block's own room drew the mobile headline on the desktop frame.
    await _pump(tester, _hub(), width: 1440);

    expect(_headlineSize(tester), 54);
  });

  testWidgets('the headline changes frame at the phone rung of the window', (
    tester,
  ) async {
    // `Breakpoints.phone` is 720 logical; under `GlobalUiScale` that is 864
    // real px, and the rung is inclusive on the phone side.
    await _pump(tester, _hub(), width: 864);

    expect(_headlineSize(tester), 36);

    await _pump(tester, _hub(), width: 865);

    expect(_headlineSize(tester), 54);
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
