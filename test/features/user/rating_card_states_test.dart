import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/user/application/ratings_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_chart.dart';

const int _userId = 7;

/// A profile with nothing finished — what the panel is handed in these tests.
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

/// The card used to substitute a fixture whenever the real answer was missing.
///
/// `AsyncValue.value` is null in loading *and* in error, and the old code read
/// it with `?? ratingModes` — so a request still in flight and a request that
/// had failed both drew a full 52-week history under named tabs, including an
/// `Ultrabullet` tab no [GameSpeedClass] can produce. These are the three
/// states that replaced it.
UserRatingSeries _series({
  required GameSpeedClass speed,
  required int games,
  int rating = 1620,
}) => UserRatingSeries(
  rating: UserRating(
    variant: GameVariant.classic,
    speed: speed,
    rating: rating,
    rd: 60,
    gamesCount: games,
    peak: rating + 40,
    lowest: rating - 90,
    lastPlayedAt: DateTime(2026, 8, 20),
  ),
  history: List.generate(
    6,
    (i) => RatingHistoryPoint(
      rating: rating - 20 + i * 5,
      at: DateTime(2026, 7, 1).add(Duration(days: i * 7)),
    ),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  Future<List<UserRatingSeries>> Function(Ref ref) answer, {
  bool isSettled = true,
  int rating = 1620,
}) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      // Riverpod retries a failed provider by default, which flips it straight
      // back to loading — so the error branch under test would never render.
      retry: (retryCount, error) => null,
      overrides: [
        userRatingSeriesProvider(_userId).overrideWith(answer),
        // The detailed panel behind the "All stats" toggle asks the server for
        // itself. Its own tests cover it; here it must only not interfere.
        profileStatsProvider(_userId).overrideWith((ref) async => _noStats),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: RatingCard(rating: rating, userId: _userId),
            ),
          ),
        ),
      ),
    ),
  );

  isSettled ? await tester.pumpAndSettle() : await tester.pump();
}

void main() {
  testWidgets('a failed request offers a retry, and draws no chart', (
    tester,
  ) async {
    await _pump(
      tester,
      (ref) => Future<List<UserRatingSeries>>.error(Exception('boom')),
    );

    expect(find.text("Couldn't load ratings"), findsOneWidget);
    expect(find.byType(RatingChart), findsNothing);
  });

  testWidgets('a request still in flight draws no chart either', (
    tester,
  ) async {
    // The state that was hardest to see and easiest to get wrong: on a slow
    // connection this frame is on screen for as long as the request takes.
    // A future nothing ever completes: no timer to leave pending, and the
    // provider stays in `loading` for as long as the frame is inspected.
    await _pump(
      tester,
      (ref) => Completer<List<UserRatingSeries>>().future,
      isSettled: false,
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.byType(RatingChart), findsNothing);
  });

  testWidgets('nobody who has never been rated is given a rating history', (
    tester,
  ) async {
    // Categories exist with zero games each — which is what the server returns
    // for a fresh account, and used to draw thirteen flat lines at 1500.
    await _pump(
      tester,
      (ref) async => [
        _series(speed: GameSpeedClass.blitz, games: 0, rating: 1500),
        _series(speed: GameSpeedClass.rapid, games: 0, rating: 1500),
      ],
    );

    expect(find.text('No rated games yet'), findsOneWidget);
    expect(find.byType(RatingChart), findsNothing);
    expect(find.textContaining('1500'), findsNothing);
  });

  testWidgets('a mode nobody has played reads as dashes, not as the word null', (
    tester,
  ) async {
    // The stats summary used to interpolate three nullable ints straight into
    // strings, so selecting a tab for a mode with no games printed "null" three
    // times over — the same lie as the flat 1500 it replaced, only less
    // convincing. The panel that replaced it must not find a new way to do it.
    await _pump(
      tester,
      (ref) async => [_series(speed: GameSpeedClass.blitz, games: 42)],
    );

    // Bullet is in the tab strip and this account has no bullet series at all.
    await tester.ensureVisible(find.text('Bullet'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Bullet'));
    await tester.pumpAndSettle();

    // A mode with nothing played says so, in as many words, and prints no
    // number it does not have.
    expect(find.textContaining('null'), findsNothing);
    expect(find.text('No finished games yet'), findsOneWidget);
  });

  testWidgets('a real history is charted, and names no mode nobody can play', (
    tester,
  ) async {
    await _pump(
      tester,
      (ref) async => [_series(speed: GameSpeedClass.blitz, games: 42)],
    );

    expect(find.byType(RatingChart), findsOneWidget);

    // The fixture's own invention: a speed bucket the backend has no value for.
    expect(find.textContaining('Ultrabullet'), findsNothing);
    expect(find.textContaining('ultra'), findsNothing);
  });

  /// The mockup's header reads "Rating 1847 ↑12": the headline rating and how
  /// far it has moved over the window the chart shows (EG-774).
  group('the header trend', () {
    UserRatingSeries blitz({required int current, required List<int> past}) {
      final now = DateTime.now();

      return UserRatingSeries(
        rating: UserRating(
          variant: GameVariant.classic,
          speed: GameSpeedClass.blitz,
          rating: current,
          rd: 60,
          gamesCount: 40,
          peak: current + 10,
          lowest: current - 60,
          lastPlayedAt: now,
        ),
        history: [
          RatingHistoryPoint(
            rating: past[0],
            at: now.subtract(const Duration(days: 80)),
          ),
          RatingHistoryPoint(
            rating: past[1],
            at: now.subtract(const Duration(days: 40)),
          ),
        ],
      );
    }

    testWidgets('states the rise over the selected range, and follows it', (
      tester,
    ) async {
      await _pump(
        tester,
        (ref) async => [
          blitz(current: 1847, past: [1835, 1841]),
        ],
        rating: 1847,
      );

      expect(find.text('↑12'), findsOneWidget);

      await tester.tap(find.text('30 days'));
      await tester.pumpAndSettle();

      expect(find.text('↑6'), findsOneWidget);
      expect(find.text('↑12'), findsNothing);
    });

    testWidgets('a fall is stated as one', (tester) async {
      await _pump(
        tester,
        (ref) async => [
          blitz(current: 1820, past: [1835, 1841]),
        ],
        rating: 1820,
      );

      expect(find.text('↓15'), findsOneWidget);
    });

    testWidgets('no move is no arrow', (tester) async {
      await _pump(
        tester,
        (ref) async => [
          blitz(current: 1841, past: [1841, 1841]),
        ],
        rating: 1841,
      );

      expect(find.textContaining('↑'), findsNothing);
      expect(find.textContaining('↓'), findsNothing);
    });
  });
}
