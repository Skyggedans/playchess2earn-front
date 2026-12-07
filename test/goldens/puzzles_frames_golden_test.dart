// Pixel goldens: rasterised on Linux with the bundled fonts at DPR 1. The tag
// lets a host that renders differently leave them out with one flag,
// `flutter test --exclude-tags golden`, instead of editing the files.
@Tags(['golden'])
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzles_page.dart';

import '../support/pump_at.dart';
import '../support/signed_in_puzzler.dart';

/// A picture of each frame in `design/Puzzles Frames.html`.
///
/// The layout test next door pins the arithmetic — column counts, ratios, which
/// block sits where. This pins everything that has no number: fills, gradients,
/// radii, weights, the rhythm between them. It is the only thing in the suite
/// that would notice a card going flat.
///
/// Regenerate with `flutter test test/goldens --update-goldens`, never across
/// the whole tree. These were rasterised on Linux; a CI host that renders
/// differently has to either match it or skip them.
///
/// The view is set to the full frame height rather than scrolled — the page is
/// a scroll view, and a shorter viewport would photograph the top of it.
///
/// **Both numbers passed to [_shoot] are the window's, and the page lays out
/// inside [GlobalUiScale].** A 1440 desktop reaches it as 1200 logical pixels,
/// so the picture is 1200 wide, and the height has to be the logical page's
/// times the factor or the tail of the page is cropped away without failing
/// anything. Narrowing the frame made the page taller, which is how the
/// sponsors pair next door turned out to have been clipping its directory.
/// The server clock the fixture is frozen at; the open seats' waits are
/// measured from it, so the picture never depends on the wall clock.
final _serverNow = DateTime(2026, 9, 11, 12);

final _hub = PuzzleHub(
  rating: 1486,
  dayStreak: 12,
  earned7d: 184,
  isFreeAvailable: true,
  modes: [
    PuzzleModeInfo(
      key: PuzzleMode.duel,
      seats: 2,
      stakes: [5, 10, 25, 50],
      rakeBps: 1000,
      isAvailable: true,
      isPopular: true,
    ),
    PuzzleModeInfo(
      key: PuzzleMode.tournament,
      seats: 16,
      stakes: [3, 5, 10],
      rakeBps: 1200,
      isAvailable: true,
    ),
    PuzzleModeInfo(
      key: PuzzleMode.rush,
      seats: 1,
      stakes: [5, 10, 20],
      rakeBps: 0,
      isAvailable: true,
    ),
    PuzzleModeInfo(
      key: PuzzleMode.race,
      seats: 8,
      stakes: [5, 10, 25],
      rakeBps: 800,
      isAvailable: true,
      isPopular: true,
    ),
  ],
  stats: PuzzleStats(
    rating: 1486,
    solved: 4127,
    winRatePercent: 63,
    dayStreak: 12,
    bestStreak: 31,
    netEarned: 642,
  ),
  leaderboard: PuzzleLeaderboard(
    top: [
      PuzzleLeaderboardRow(
        rank: 1,
        nickname: 'kingslayer_x',
        solved: 8421,
        earned: 12640,
      ),
      PuzzleLeaderboardRow(
        rank: 2,
        nickname: 'lazymeercat616',
        title: 'IM',
        solved: 7204,
        earned: 9310,
      ),
      PuzzleLeaderboardRow(
        rank: 3,
        nickname: 'angryswan732',
        solved: 6890,
        earned: 7455,
      ),
    ],
    you: PuzzleLeaderboardRow(
      rank: 24,
      nickname: 'winged004',
      solved: 4127,
      earned: 642,
    ),
  ),
  serverNow: _serverNow,
  // Only matched modes queue — a solo RUSH never has a seat to offer. Both
  // tables opened 45.5 s ago so a wait rendered off the server clock reads
  // "45s" whichever half-second the frame lands on.
  openSeats: [
    PuzzleOpenSeat(
      tableId: 'tbl-1',
      mode: .duel,
      stake: 5,
      pot: 10,
      seats: 2,
      seatsTaken: 1,
      openedAt: _serverNow.subtract(const Duration(milliseconds: 45500)),
      player: const PuzzleOpenSeatPlayer(
        nickname: 'lazymeercat616',
        title: 'IM',
        rating: 1512,
      ),
    ),
    PuzzleOpenSeat(
      tableId: 'tbl-2',
      mode: .race,
      stake: 10,
      pot: 40,
      seats: 6,
      seatsTaken: 3,
      openedAt: _serverNow.subtract(const Duration(milliseconds: 45500)),
      player: const PuzzleOpenSeatPlayer(
        nickname: 'angryswan732',
        rating: 1440,
      ),
    ),
  ],
);

Future<void> _shoot(WidgetTester tester, double width, double height) async {
  await pumpAtWidth(
    tester,
    width,
    const PuzzlesPage(),
    height: height,
    settle: const Duration(milliseconds: 200),
    scope: (shell) => ProviderScope(
      retry: (_, _) => null,
      overrides: [
        signedInPuzzler(),
        puzzleHubProvider.overrideWith((ref) async => _hub),
      ],
      child: shell,
    ),
  );

  // The coin and avatar glyphs are SVGs, parsed off the main thread: they lay
  // out at the right size on the first frame and only paint on a later one.
  // Two timed pumps rather than `pumpAndSettle`: the live rail's ⏳ ticks
  // every second, and a ticking clock never settles (see
  // lobby_wait_ticker_test). Well under a second in total, so the waits still
  // read the fixture's "45s".
  await tester.pump(const Duration(milliseconds: 300));
  await tester.pump(const Duration(milliseconds: 300));
}

void main() {
  testWidgets('desktop 1440', (tester) async {
    await _shoot(tester, 1440, 2640);

    await expectLater(
      find.byType(PuzzlesPage),
      matchesGoldenFile('goldens/puzzles_hub_desktop_1440.png'),
    );
  });

  testWidgets('mobile 390', (tester) async {
    await _shoot(tester, 390, 3480);

    await expectLater(
      find.byType(PuzzlesPage),
      matchesGoldenFile('goldens/puzzles_hub_mobile_390.png'),
    );
  });
}
