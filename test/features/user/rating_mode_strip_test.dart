import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/application/ratings_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_chart.dart';

import '../../support/bundled_fonts.dart';
import '../../support/pump_at.dart';

const int _userId = 7;

/// The width the Rating card really gets: the page column caps at
/// `AppLayout.contentMaxWidth` 1344, and the overview rail takes 320 of it
/// plus a 22 gap. No window makes it wider — which is why a player with all
/// thirteen tabs has them clipped on every screen there is.
const double _cardWidth = 1344 - 320 - 22;

/// The last tab in the strip, and the one furthest out of reach.
const String _farthestMode = 'Racing Kings';

const ProfileStats _noStats = ProfileStats(
  isProvisional: false,
  games: ProfileGamesBreakdown(
    total: 0,
    rated: 0,
    tournament: 0,
    casual: 0,
    timePlayed: Duration.zero,
  ),
  results: ProfileResults(wins: 0, draws: 0, losses: 0, disconnects: 0),
  extremes: ProfileExtremes(
    bestWinStreak: 0,
    currentWinStreak: 0,
    bestLossStreak: 0,
    currentLossStreak: 0,
    bestGamesInARow: 0,
    currentGamesInARow: 0,
  ),
  bestVictories: [],
  worstDefeats: [],
);

/// A player with games in every mode, so the strip carries all twelve tabs.
/// Only played modes get a tab (EG-812), and this is the most the strip can
/// ever hold.
List<UserRatingSeries> get _everyMode => [
  for (final speed in GameSpeedClass.values) _series(.classic, speed),
  for (final variant in profileVariantModes) _series(variant, .blitz),
];

UserRatingSeries _series(GameVariant variant, GameSpeedClass speed) =>
    UserRatingSeries(
      rating: UserRating(
        variant: variant,
        speed: speed,
        rating: 1620,
        rd: 60,
        gamesCount: 42,
        peak: 1660,
        lowest: 1530,
        lastPlayedAt: DateTime(2026, 8, 20),
      ),
      history: List.generate(
        6,
        (i) => RatingHistoryPoint(
          rating: 1600 + i * 5,
          at: DateTime(2026, 7, 1).add(Duration(days: i * 7)),
        ),
      ),
    );

Future<void> _pump(WidgetTester tester) => pumpAtArea(
  tester,
  _cardWidth,
  const RatingCard(rating: 1620, userId: _userId),
  isScrollable: true,
  scope: (shell) => ProviderScope(
    overrides: [
      userRatingSeriesProvider(_userId).overrideWith((ref) async => _everyMode),
      profileStatsProvider.overrideWith((ref, args) async => _noStats),
      profileDailyActivityProvider.overrideWith((ref, args) async => const []),
    ],
    child: shell,
  ),
);

/// The tab strip itself — the innermost scroll view above a tab, rather than
/// the page the card is scrolled on.
Finder get _strip => find
    .ancestor(
      of: find.text('Bullet'),
      matching: find.byType(SingleChildScrollView),
    )
    .first;

/// Turns a wheel with no horizontal tilt over the tab strip — every mouse that
/// is not a trackpad.
Future<void> _wheel(WidgetTester tester, double dy) async {
  final pointer = TestPointer(1, PointerDeviceKind.mouse);
  final at = tester.getCenter(_strip);

  await tester.sendEventToBinding(pointer.hover(at));
  await tester.sendEventToBinding(pointer.scroll(Offset(0, dy)));

  await tester.pumpAndSettle();
}

/// Keeps turning it until the strip stops moving, the way somebody looking for
/// the last tab would.
Future<void> _wheelToEnd(WidgetTester tester) async {
  for (final _ in Iterable<int>.generate(20)) {
    final before = _position(tester).pixels;

    await _wheel(tester, 400);

    if (_position(tester).pixels == before) return;
  }
}

ScrollPosition _position(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.descendant(of: _strip, matching: find.byType(Scrollable)),
    )
    .position;

bool _isWhollyVisible(WidgetTester tester, Finder item) {
  final strip = tester.getRect(_strip);
  final rect = tester.getRect(item);

  return rect.left >= strip.left - 0.5 && rect.right <= strip.right + 0.5;
}

void main() {
  // The tabs are measured against the card's real width here, so they have to
  // be drawn in the real face: the placeholder one runs nearly twice as wide.
  setUpAll(loadBundledFonts);

  testWidgets('the mode strip does not fit the card it lives in', (
    tester,
  ) async {
    // The premise of the rest of this file. It is not a narrow-window case:
    // the tabs are fixed-size and the card never gets wider than this.
    await _pump(tester);

    final content = tester.getSize(
      find.descendant(of: _strip, matching: find.byType(Row)).first,
    );

    expect(content.width, greaterThan(_cardWidth));
  });

  testWidgets('every mode can be reached with a mouse wheel alone', (
    tester,
  ) async {
    await _pump(tester);

    expect(_isWhollyVisible(tester, find.text(_farthestMode)), isFalse);

    // No shift, no trackpad, no keyboard — just the wheel, until the strip
    // has nowhere further to go.
    await _wheelToEnd(tester);

    expect(_isWhollyVisible(tester, find.text(_farthestMode)), isTrue);

    await tester.tap(find.text(_farthestMode));
    await tester.pumpAndSettle();

    final chart = tester.widget<RatingChart>(find.byType(RatingChart));

    expect(chart.series.map((s) => s.name), [_farthestMode]);
  });

  testWidgets('selecting a tab does not shunt the strip out from under it', (
    tester,
  ) async {
    // Bringing the selection into view has to be the shortest move that does
    // it: a tab the user has just scrolled to and clicked must not be
    // re-aligned to an edge under their hand.
    await _pump(tester);

    await _wheelToEnd(tester);

    final horde = find.text('Horde');
    final resting = _position(tester).pixels;

    expect(_isWhollyVisible(tester, horde), isTrue);

    await tester.tap(horde);
    await tester.pumpAndSettle();

    expect(_position(tester).pixels, resting);
    expect(_isWhollyVisible(tester, horde), isTrue);
  });

  testWidgets('a clipped strip says, to a mouse, that there is more', (
    tester,
  ) async {
    await _pump(tester);

    final mouse = await tester.createGesture(kind: PointerDeviceKind.mouse);

    await mouse.addPointer(location: tester.getCenter(_strip));

    addTearDown(mouse.removePointer);

    await tester.pumpAndSettle();

    // Resting at the start, the strip is cut at its right edge and whole at
    // its left — the cut is the only one that needs announcing.
    expect(find.byIcon(Icons.chevron_right), findsOneWidget);
    expect(find.byIcon(Icons.chevron_left), findsNothing);
  });
}
