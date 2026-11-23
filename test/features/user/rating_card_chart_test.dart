import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/application/ratings_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/daily_activity.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/domain/repositories/rating_repository.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/rating_chart_model.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_chart.dart';

import '../../support/pump_at.dart';

const int _userId = 7;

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

/// Today's UTC day, and the one [n] days before it — the card reads the
/// clock, so the fixtures are laid out around it.
DateTime _daysAgo(int n) => utcDay(DateTime.now()).subtract(Duration(days: n));

String _iso(DateTime day) => day.toIso8601String().substring(0, 10);

/// The owner's screenshot: blitz from 1666 to 1726, every other mode unplayed.
final UserRatingSeries _blitz = UserRatingSeries(
  rating: UserRating(
    variant: .classic,
    speed: .blitz,
    rating: 1726,
    rd: 60,
    gamesCount: 42,
    peak: 1730,
    lowest: 1600,
    lastPlayedAt: DateTime.now(),
  ),
  history: [
    RatingHistoryPoint(
      rating: 1666,
      at: _daysAgo(200).add(const Duration(hours: 12)),
    ),
    RatingHistoryPoint(
      rating: 1690,
      at: _daysAgo(45).add(const Duration(hours: 9)),
    ),
    RatingHistoryPoint(
      rating: 1700,
      at: _daysAgo(10).add(const Duration(hours: 9)),
    ),
    RatingHistoryPoint(
      rating: 1714,
      at: _daysAgo(4).add(const Duration(hours: 9)),
    ),
    RatingHistoryPoint(
      rating: 1726,
      at: _daysAgo(4).add(const Duration(hours: 20)),
    ),
  ],
);

final List<DailyActivity> _activity = [
  DailyActivity(day: _daysAgo(10), staked: 1, rated: 0, casual: 0),
  DailyActivity(day: _daysAgo(4), staked: 2, rated: 1, casual: 3),
  DailyActivity(day: _daysAgo(2), staked: 0, rated: 0, casual: 4),
];

class _FakeRatings implements RatingRepository {
  final List<({int days, GameVariant? variant, GameSpeedClass? speed})>
  activityAsks = [];

  @override
  Future<List<UserRating>> getRatings({required int userId}) async => [
    _blitz.rating,
  ];

  @override
  Future<List<RatingHistoryPoint>> getRatingHistory({
    required int userId,
    required GameVariant variant,
    required GameSpeedClass speed,
  }) async => _blitz.history;

  @override
  Future<ProfileStats> getStats({
    required int userId,
    GameVariant? variant,
    GameSpeedClass? speed,
  }) async => _noStats;

  @override
  Future<List<DailyActivity>> getDailyActivity({
    required int userId,
    required int days,
    GameVariant? variant,
    GameSpeedClass? speed,
  }) async {
    activityAsks.add((days: days, variant: variant, speed: speed));

    return _activity;
  }
}

Future<_FakeRatings> _pump(WidgetTester tester, {double width = 1440}) async {
  final fake = _FakeRatings();

  await pumpAtWidth(
    tester,
    width,
    const SingleChildScrollView(
      child: RatingCard(rating: 1726, userId: _userId),
    ),
    scope: (shell) => ProviderScope(
      overrides: [ratingRepositoryProvider.overrideWithValue(fake)],
      child: shell,
    ),
  );

  await tester.pumpAndSettle();

  return fake;
}

Finder _point(DateTime day) =>
    find.byKey(ValueKey('rating-point-Blitz-${_iso(day)}'));

Finder _bar(DateTime day) => find.byKey(ValueKey('activity-bar-${_iso(day)}'));

Finder _segment(String kind, DateTime day) =>
    find.byKey(ValueKey('activity-$kind-${_iso(day)}'));

void main() {
  group('the points', () {
    testWidgets('mark each day with rated games, and only those', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.text('Blitz'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('30 days'));
      await tester.pumpAndSettle();

      expect(_point(_daysAgo(10)), findsOneWidget);
      expect(_point(_daysAgo(4)), findsOneWidget);
      // A day with only free games moves no rating, so it has no point.
      expect(_point(_daysAgo(2)), findsNothing);
      expect(_point(_daysAgo(200)), findsNothing);
    });

    testWidgets('a tap says the day, its games and what they did', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.text('Blitz'));
      await tester.pumpAndSettle();

      await tester.tap(_point(_daysAgo(4)));
      await tester.pumpAndSettle();

      final tooltip = find.byKey(const ValueKey('rating-point-tooltip'));

      expect(tooltip, findsOneWidget);
      expect(
        find.descendant(of: tooltip, matching: find.text('2 rated games')),
        findsOneWidget,
      );
      expect(
        find.descendant(of: tooltip, matching: find.textContaining('▲26')),
        findsOneWidget,
      );
    });
  });

  group('the activity strip', () {
    testWidgets('has a bar a day, split into staked, rated and free', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.text('30 days'));
      await tester.pumpAndSettle();

      expect(_bar(_daysAgo(29)), findsOneWidget);
      expect(_bar(_daysAgo(0)), findsOneWidget);

      final staked = tester.getSize(_segment('staked', _daysAgo(4))).height;
      final rated = tester.getSize(_segment('rated', _daysAgo(4))).height;
      final casual = tester.getSize(_segment('casual', _daysAgo(4))).height;

      expect(staked, closeTo(rated * 2, 0.5));
      expect(casual, closeTo(rated * 3, 0.5));
      expect(rated, greaterThan(0));

      // The free games' day: a free bar and nothing else.
      expect(
        tester.getSize(_segment('casual', _daysAgo(2))).height,
        greaterThan(0),
      );
      expect(_segment('staked', _daysAgo(2)), findsNothing);

      final legend = find.byKey(const ValueKey('activity-legend'));

      for (final kind in ['Staked', 'Rated', 'Free']) {
        expect(
          find.descendant(of: legend, matching: find.text(kind)),
          findsOneWidget,
        );
      }
    });

    testWidgets('folds into weeks for a year, and asks for the period only', (
      tester,
    ) async {
      final fake = await _pump(tester);

      await tester.tap(find.text('Year'));
      await tester.pumpAndSettle();

      expect(fake.activityAsks.last.days, 365);
      expect(_bar(_daysAgo(6)), findsOneWidget);
      expect(_bar(_daysAgo(0)), findsNothing);
    });

    testWidgets('follows the tab: a classic speed asks for that speed', (
      tester,
    ) async {
      final fake = await _pump(tester);

      expect(fake.activityAsks.last.variant, isNull);

      await tester.tap(find.text('Blitz'));
      await tester.pumpAndSettle();

      expect(fake.activityAsks.last.variant, GameVariant.classic);
      expect(fake.activityAsks.last.speed, GameSpeedClass.blitz);
    });
  });

  group('the axes and the header', () {
    testWidgets('the y-axis is fitted to the line, not to 800-1800', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tap(find.text('Blitz'));
      await tester.pumpAndSettle();

      final chart = tester.widget<RatingChart>(find.byType(RatingChart));

      expect(chart.axis.min, greaterThan(1600));
      expect(chart.axis.max, lessThan(1800));
    });

    testWidgets('the header states the move over the period', (tester) async {
      await _pump(tester);

      await tester.tap(find.text('6 months'));
      await tester.pumpAndSettle();

      expect(find.text('▲60'), findsOneWidget);

      await tester.tap(find.text('30 days'));
      await tester.pumpAndSettle();

      expect(find.text('▲36'), findsOneWidget);
    });

    testWidgets('the line ends on its current value', (tester) async {
      await _pump(tester);

      await tester.tap(find.text('Blitz'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('rating-end-Blitz')), findsOneWidget);
      expect(
        find.descendant(
          of: find.byKey(const ValueKey('rating-end-Blitz')),
          matching: find.text('1726'),
        ),
        findsOneWidget,
      );
    });
  });

  group('unplayed modes', () {
    testWidgets('are neither tabs nor lines, but one chip that lists them', (
      tester,
    ) async {
      await _pump(tester);

      expect(find.text('Bullet'), findsNothing);
      expect(find.text('Racing Kings'), findsNothing);
      expect(find.textContaining('not played ·'), findsNothing);

      final chart = tester.widget<RatingChart>(find.byType(RatingChart));

      expect(chart.series.map((s) => s.name), ['Blitz']);

      await tester.tap(find.text('11 variants not played'));
      await tester.pumpAndSettle();

      expect(find.text('Bullet'), findsOneWidget);
      expect(find.text('Racing Kings'), findsOneWidget);
    });
  });

  group('the card fits', () {
    for (final width in [1440.0, 390.0]) {
      testWidgets('at $width, nothing overflows and the strip is inside it', (
        tester,
      ) async {
        await _pump(tester, width: width);

        expect(tester.takeException(), isNull);

        final card = tester.getRect(find.byType(RatingCard));
        final first = tester.getRect(_bar(_daysAgo(90)));
        final last = tester.getRect(_bar(_daysAgo(0)));

        expect(first.left, greaterThanOrEqualTo(card.left));
        expect(last.right, lessThanOrEqualTo(card.right));
        expect(last.left, greaterThan(first.left));
      });
    }
  });
}
