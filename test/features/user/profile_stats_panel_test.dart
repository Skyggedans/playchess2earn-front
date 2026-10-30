import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/ratings_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_stats.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_stats_panel.dart';

const int _userId = 7;

/// The panel design/profile-stats.jsx asks for, against the four tiles it
/// replaced. What is pinned here is the part that made those four tiles a lie:
/// a figure the server cannot answer must read as a dash, never as a zero and
/// never as the word "null" — and a profile with no games must say so rather
/// than draw a panel of noughts.
ProfileStats _stats({
  int? rating = 1620,
  int? deviation = 48,
  bool isProvisional = false,
  int? progression = 23,
  int total = 100,
  int rated = 50,
  int tournament = 20,
  int casual = 30,
  int wins = 60,
  int draws = 10,
  int losses = 30,
  int disconnects = 4,
  int? averageOpponent = 1584,
  int? highest = 1720,
  DateTime? highestAt,
  List<ProfileStatGame> best = const [],
  List<ProfileStatGame> worst = const [],
}) => ProfileStats(
  rating: rating,
  deviation: deviation,
  isProvisional: isProvisional,
  progressionLast12: progression,
  games: ProfileGamesBreakdown(
    total: total,
    rated: rated,
    tournament: tournament,
    casual: casual,
    timePlayed: const Duration(hours: 13, minutes: 20),
  ),
  results: ProfileResults(
    wins: wins,
    draws: draws,
    losses: losses,
    disconnects: disconnects,
    averageOpponentRating: averageOpponent,
  ),
  extremes: ProfileExtremes(
    highestRating: highest,
    highestRatingAt: highestAt,
    lowestRating: 1410,
    lowestRatingAt: DateTime(2026, 6, 30),
    bestWinStreak: 7,
    currentWinStreak: 2,
    bestLossStreak: 3,
    currentLossStreak: 0,
    bestGamesInARow: 11,
    currentGamesInARow: 4,
    longestSession: const Duration(hours: 2, minutes: 40),
    averageSession: const Duration(minutes: 55),
  ),
  bestVictories: best,
  worstDefeats: worst,
);

/// The height of the bordered card a tag sits in.
///
/// The nearest `Container` above the tag is the card itself — every tile in the
/// panel writes its tag as a direct child of the Column inside its own
/// `Container`. Measured with `getSize`, which is logical pixels; `getRect`
/// would be window pixels and the two must never meet in one expectation.
double _cardHeight(WidgetTester tester, String tag) => tester
    .getSize(
      find.ancestor(of: find.text(tag), matching: find.byType(Container)).first,
    )
    .height;

Future<void> _pump(
  WidgetTester tester,
  Future<ProfileStats> Function(Ref ref) answer, {
  bool isSettled = true,
  Size size = const Size(1100, 1600),
}) async {
  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      // A provider that failed once is retried, which resolves the error branch
      // before it can be looked at.
      retry: (retryCount, error) => null,
      overrides: [profileStatsProvider(_userId).overrideWith(answer)],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: ProfileStatsPanel(userId: _userId, modeLabel: 'Overall'),
            ),
          ),
        ),
      ),
    ),
  );

  isSettled ? await tester.pumpAndSettle() : await tester.pump();
}

void main() {
  testWidgets('the four blocks the mockup asks for are all drawn', (
    tester,
  ) async {
    await _pump(
      tester,
      (ref) async => _stats(
        highestAt: DateTime(2025, 12, 30),
        best: [
          ProfileStatGame(
            gameId: 'g1',
            opponentNickname: 'kingslayer_x',
            ratingDelta: 19,
            playedAt: DateTime(2026, 5, 12),
          ),
        ],
        worst: [
          ProfileStatGame(
            gameId: 'g2',
            opponentNickname: 'novice_neo',
            ratingDelta: -21,
            playedAt: DateTime(2026, 1, 17),
          ),
        ],
      ),
    );

    expect(find.text('Overall rating '), findsNothing); // it is one rich span
    expect(find.textContaining('Games · 100 total'), findsOneWidget);
    expect(find.textContaining('Results · avg opponent 1584'), findsOneWidget);
    expect(find.text('Disconnections'), findsOneWidget);
    expect(find.text('Highest rating'), findsOneWidget);
    expect(find.text('Dec 30, 2025'), findsOneWidget);
    expect(find.text('kingslayer_x'), findsOneWidget);
    expect(find.text('+19'), findsOneWidget);
    expect(find.text('novice_neo'), findsOneWidget);
    expect(find.text('−21'), findsOneWidget);
    expect(find.text('13 h 20 m'), findsOneWidget);
  });

  testWidgets('the three game buckets add up to the total', (tester) async {
    await _pump(tester, (ref) async => _stats());

    // 50 + 20 + 30 of 100. A tournament game is rated and is counted once, so
    // the shares beside them make a hundred.
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('20%'), findsOneWidget);
    expect(find.text('30%'), findsWidgets);
  });

  testWidgets('a figure the server cannot answer is a dash, not a zero', (
    tester,
  ) async {
    await _pump(
      tester,
      (ref) async => _stats(
        rating: null,
        deviation: null,
        progression: null,
        averageOpponent: null,
        highest: null,
      ),
    );

    expect(find.textContaining('null'), findsNothing);
    // Without an average, the tag says what it is and claims nothing more.
    expect(find.text('Results'), findsOneWidget);
    expect(find.textContaining('avg opponent'), findsNothing);
    expect(find.text('—'), findsWidgets);
  });

  testWidgets('a provisional rating says so', (tester) async {
    await _pump(tester, (ref) async => _stats(isProvisional: true));

    expect(find.textContaining('(provisional)'), findsOneWidget);
  });

  testWidgets('nothing played is said in words, not drawn as noughts', (
    tester,
  ) async {
    await _pump(
      tester,
      (ref) async => _stats(
        total: 0,
        rated: 0,
        tournament: 0,
        casual: 0,
        wins: 0,
        draws: 0,
        losses: 0,
        disconnects: 0,
      ),
    );

    expect(find.text('No finished games yet'), findsOneWidget);
    expect(find.text('Victories'), findsNothing);
  });

  testWidgets('a request in flight is a spinner, not an empty panel', (
    tester,
  ) async {
    await _pump(
      tester,
      (ref) => Completer<ProfileStats>().future,
      isSettled: false,
    );

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    expect(find.text('No finished games yet'), findsNothing);
  });

  testWidgets('a failure offers a retry rather than an empty panel', (
    tester,
  ) async {
    await _pump(tester, (ref) => Future<ProfileStats>.error(Exception('boom')));

    expect(find.text("Couldn't load the statistics"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No finished games yet'), findsNothing);
  });

  testWidgets('a phone fits the panel without overflowing sideways', (
    tester,
  ) async {
    // Four columns in 390px broke every label mid-word in the panel this
    // replaces; the same grids are here, so the same risk is.
    await tester.binding.setSurfaceSize(const Size(390, 2400));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          profileStatsProvider(_userId).overrideWith((ref) async => _stats()),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            supportedLocales: AppLocaleUtils.supportedLocales,
            home: const Scaffold(
              body: SingleChildScrollView(
                child: ProfileStatsPanel(userId: _userId, modeLabel: 'Blitz'),
              ),
            ),
          ),
        ),
      ),
    );

    await tester.pumpAndSettle();

    expect(tester.takeException(), isNull);
    expect(find.text('Victories'), findsOneWidget);
  });

  testWidgets(
    'the rated-games pair shares a height when only one of them is empty',
    (tester) async {
      // The commonest shape of this row, and the one that shows it worst: a
      // mode where a rated game has been lost and none won. The empty card is
      // a muted line in 24px of padding, the card beside it a single 13px row.
      await _pump(
        tester,
        (ref) async => _stats(
          worst: [
            ProfileStatGame(
              gameId: 'g2',
              opponentNickname: 'Moykin',
              ratingDelta: -52,
              playedAt: DateTime(2026, 8, 13),
            ),
          ],
        ),
      );

      expect(find.text('No rated games in this mode yet'), findsOneWidget);
      expect(
        _cardHeight(tester, 'Worst rated defeats'),
        _cardHeight(tester, 'Best rated victories'),
      );
    },
  );

  testWidgets('the games and results cards share a height', (tester) async {
    // Three bar rows and a footer against four bar rows: never the same height
    // on their own.
    await _pump(tester, (ref) async => _stats());

    expect(
      _cardHeight(tester, 'Results · avg opponent 1584'),
      _cardHeight(tester, 'Games · 100 total'),
    );
  });

  testWidgets('an extremes label that wraps lifts the tile beside it too', (
    tester,
  ) async {
    // Two columns of 172px: "Games in a row" takes two lines where "Max
    // session" takes one.
    await _pump(tester, (ref) async => _stats(), size: const Size(390, 2400));

    expect(
      _cardHeight(tester, 'Max session'),
      _cardHeight(tester, 'Games in a row'),
    );
  });
}
