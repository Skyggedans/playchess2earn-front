import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/recent_games_card.dart';

import 'profile_fixtures.dart';

const int _userId = 7;

/// The profile history lists one row per finished ROUND (EG-490): a staked
/// series is several rows under one game id, told apart by their round.
///
/// Mounted under a router so a tap is followed to the address it opens — the
/// thing the row is for.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required List<ProfileGame> games,
  double width = 1500,
}) async {
  await tester.binding.setSurfaceSize(Size(width, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(body: SingleChildScrollView(child: child)),
      ),
      GoRoute(
        path: '/:id',
        builder: (_, state) => Scaffold(body: Text('opened ${state.uri}')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        profileGamesProvider(_userId).overrideWith((ref) async => games),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

Widget _tab() => GamesTab(user: profileUserFixture(), userId: _userId);

Widget _card() => RecentGamesCard(
  user: profileUserFixture(),
  userId: _userId,
  onSeeAll: () {},
);

/// Round [round] of the two-round series `g-s`, which ended on August 10.
ProfileGame _seriesRound(int round) => profileGameFixture(
  id: 'g-s',
  opponent: 'seriesOpp',
  playedAt: DateTime(2026, 8, 10, 10, 15 * round),
  roundNumber: round,
  roundCount: 2,
);

/// The single-round game `g-1`.
ProfileGame _single({DateTime? playedAt}) => profileGameFixture(
  opponent: 'singleOpp',
  playedAt: playedAt ?? DateTime(2026, 8, 12),
);

/// Opens every folded match on the page to its rounds (EG-814).
Future<void> _expand(WidgetTester tester) async {
  final toggles = find.byTooltip(t.user.profile.games.showRounds);

  while (toggles.evaluate().isNotEmpty) {
    await tester.tap(toggles.first);
    await tester.pumpAndSettle();
  }
}

/// The vertical position of [text] — enough to read the order of the rows.
double _y(WidgetTester tester, String text) =>
    tester.getTopLeft(find.text(text)).dy;

/// The figure drawn over a count-stat filter's [label].
String _countOf(WidgetTester tester, String label) {
  final filter = find
      .ancestor(of: find.text(label), matching: find.byType(Column))
      .first;

  return tester
      .widgetList<Text>(
        find.descendant(of: filter, matching: find.byType(Text)),
      )
      .first
      .data!;
}

void main() {
  final copy = t.user.profile;

  group('the Games tab', () {
    testWidgets('a round of a series says which round it is', (tester) async {
      await _pump(
        tester,
        _tab(),
        games: [_seriesRound(2), _seriesRound(1), _single()],
      );

      await _expand(tester);

      expect(find.text(copy.games.round(n: 2)), findsOneWidget);
      expect(find.text(copy.games.round(n: 1)), findsOneWidget);
    });

    testWidgets('and opens the game on that round', (tester) async {
      await _pump(tester, _tab(), games: [_seriesRound(2), _seriesRound(1)]);

      await _expand(tester);

      await tester.tap(find.text(copy.games.round(n: 2)));
      await tester.pumpAndSettle();

      expect(find.text('opened /g-s?round=2'), findsOneWidget);
    });

    testWidgets('a single-round game looks and opens as it always did', (
      tester,
    ) async {
      await _pump(tester, _tab(), games: [_single()]);

      expect(find.textContaining('Round'), findsNothing);

      await tester.tap(find.text(copy.result.whiteWins));
      await tester.pumpAndSettle();

      expect(find.text('opened /g-1'), findsOneWidget);
    });

    testWidgets('an annulled round says so instead of claiming a result', (
      tester,
    ) async {
      // White won it on the board, and white is who the row is about. A
      // fair-play verdict took the result away: no "victorious", no 1–0.
      await _pump(
        tester,
        _tab(),
        games: [
          profileGameFixture(
            opponent: 'annulledOpp',
            playedAt: DateTime(2026, 8, 10),
            isAnnulled: true,
          ),
        ],
      );

      expect(find.text(copy.result.annulled), findsOneWidget);
      expect(find.text(copy.result.whiteWins), findsNothing);

      for (final score in ['1', '0', '½']) {
        expect(
          find.descendant(
            of: find.byType(GamePlayers),
            matching: find.text(score),
          ),
          findsNothing,
          reason: 'score $score',
        );
      }
    });

    testWidgets('on a phone, where there is no Result column, too', (
      tester,
    ) async {
      // Below 560px the Result column is dropped, and with it the only place
      // a wide row says "Annulled" — so the players block says it instead,
      // rather than leaving two dashes for the reader to guess at.
      await _pump(
        tester,
        _tab(),
        width: 390,
        games: [
          profileGameFixture(
            opponent: 'annulledOpp',
            playedAt: DateTime(2026, 8, 10),
            isAnnulled: true,
          ),
        ],
      );

      expect(find.text(copy.games.colResult.toUpperCase()), findsNothing);
      expect(
        find.descendant(
          of: find.byType(GamePlayers),
          matching: find.text(copy.result.annulled),
        ),
        findsOneWidget,
      );
    });

    testWidgets('and a phone row that was not annulled says nothing extra', (
      tester,
    ) async {
      await _pump(tester, _tab(), width: 390, games: [_single()]);

      expect(find.text(copy.result.annulled), findsNothing);
    });

    testWidgets('an annulled round counts as no win, loss or draw', (
      tester,
    ) async {
      await _pump(
        tester,
        _tab(),
        games: [
          profileGameFixture(
            id: 'g-a',
            opponent: 'annulledOpp',
            playedAt: DateTime(2026, 8, 14),
            isAnnulled: true,
          ),
          profileGameFixture(
            id: 'g-w',
            opponent: 'wonOpp',
            playedAt: DateTime(2026, 8, 13),
          ),
          profileGameFixture(
            id: 'g-l',
            opponent: 'lostOpp',
            playedAt: DateTime(2026, 8, 12),
            winnerSide: .black,
          ),
          profileGameFixture(
            id: 'g-d',
            opponent: 'drawnOpp',
            playedAt: DateTime(2026, 8, 11),
            winnerSide: null,
          ),
        ],
      );

      expect(_countOf(tester, copy.games.filterGames), '4');
      expect(_countOf(tester, copy.games.filterWins), '1');
      expect(_countOf(tester, copy.games.filterLosses), '1');
      expect(_countOf(tester, copy.games.filterDraws), '1');

      for (final filter in [
        copy.games.filterWins,
        copy.games.filterLosses,
        copy.games.filterDraws,
      ]) {
        await tester.tap(find.text(filter));
        await tester.pumpAndSettle();

        expect(find.text('annulledOpp'), findsNothing, reason: filter);
      }
    });

    testWidgets('the newest round comes first, by when it ended', (
      tester,
    ) async {
      // Deliberately out of order: the table sorts by when each round ended,
      // not by where the server happened to put it — and a repeated id must
      // not drag a series to where its last row sat.
      await _pump(
        tester,
        _tab(),
        games: [
          profileGameFixture(
            id: 'g-old',
            opponent: 'oldOpp',
            playedAt: DateTime(2026, 8, 1),
          ),
          _seriesRound(1),
          profileGameFixture(
            id: 'g-new',
            opponent: 'newOpp',
            playedAt: DateTime(2026, 8, 20),
          ),
          _seriesRound(2),
        ],
      );

      await _expand(tester);

      final order = [
        'newOpp',
        copy.games.round(n: 2),
        copy.games.round(n: 1),
        'oldOpp',
      ].map((text) => _y(tester, text)).toList();

      expect(order, [...order]..sort());
    });

    testWidgets('oldest first puts round 1 before round 2', (tester) async {
      await _pump(
        tester,
        _tab(),
        games: [
          profileGameFixture(
            id: 'g-new',
            opponent: 'newOpp',
            playedAt: DateTime(2026, 8, 20),
          ),
          _seriesRound(2),
          _seriesRound(1),
          profileGameFixture(
            id: 'g-old',
            opponent: 'oldOpp',
            playedAt: DateTime(2026, 8, 1),
          ),
        ],
      );

      await _expand(tester);

      await tester.tap(find.text(copy.games.colDate.toUpperCase()));
      await tester.pumpAndSettle();

      final order = [
        'oldOpp',
        copy.games.round(n: 1),
        copy.games.round(n: 2),
        'newOpp',
      ].map((text) => _y(tester, text)).toList();

      expect(order, [...order]..sort());
    });

    testWidgets('rounds that ended together still read in round order', (
      tester,
    ) async {
      final at = DateTime(2026, 8, 10);

      await _pump(
        tester,
        _tab(),
        games: [
          profileGameFixture(
            id: 'g-s',
            opponent: 'seriesOpp',
            playedAt: at,
            roundCount: 2,
          ),
          profileGameFixture(
            id: 'g-s',
            opponent: 'seriesOpp',
            playedAt: at,
            roundNumber: 2,
            roundCount: 2,
          ),
        ],
      );

      await _expand(tester);

      expect(
        _y(tester, copy.games.round(n: 2)),
        lessThan(_y(tester, copy.games.round(n: 1))),
      );
    });

    testWidgets('another sort keeps a series in order among its ties', (
      tester,
    ) async {
      // Both rounds are wins, so sorting by result ties them; the tie falls
      // back to the history's own order rather than to chance.
      await _pump(
        tester,
        _tab(),
        games: [
          profileGameFixture(
            id: 'g-l',
            opponent: 'lostOpp',
            playedAt: DateTime(2026, 8, 20),
            winnerSide: .black,
          ),
          _seriesRound(1),
          _seriesRound(2),
        ],
      );

      await _expand(tester);

      await tester.tap(find.text(copy.games.colResult.toUpperCase()));
      await tester.pumpAndSettle();

      final order = [
        copy.games.round(n: 2),
        copy.games.round(n: 1),
        'lostOpp',
      ].map((text) => _y(tester, text)).toList();

      expect(order, [...order]..sort());
    });

    testWidgets('by result, an annulled round ranks below a loss', (
      tester,
    ) async {
      // An annulled round is no result at all: best results first puts it
      // last, and the other way round puts it first.
      await _pump(
        tester,
        _tab(),
        games: [
          profileGameFixture(
            id: 'g-a',
            opponent: 'annulledOpp',
            playedAt: DateTime(2026, 8, 14),
            isAnnulled: true,
          ),
          profileGameFixture(
            id: 'g-l',
            opponent: 'lostOpp',
            playedAt: DateTime(2026, 8, 13),
            winnerSide: .black,
          ),
          profileGameFixture(
            id: 'g-w',
            opponent: 'wonOpp',
            playedAt: DateTime(2026, 8, 12),
          ),
        ],
      );

      List<double> rows(List<String> opponents) =>
          opponents.map((text) => _y(tester, text)).toList();

      await tester.tap(find.text(copy.games.colResult.toUpperCase()));
      await tester.pumpAndSettle();

      final descending = rows(['wonOpp', 'lostOpp', 'annulledOpp']);

      expect(descending, [...descending]..sort());

      await tester.tap(find.text(copy.games.colResult.toUpperCase()));
      await tester.pumpAndSettle();

      final ascending = rows(['annulledOpp', 'lostOpp', 'wonOpp']);

      expect(ascending, [...ascending]..sort());
    });
  });

  group('the Recent games card', () {
    testWidgets('a round of a series says which, and opens on it', (
      tester,
    ) async {
      await _pump(tester, _card(), games: [_seriesRound(2), _seriesRound(1)]);

      await _expand(tester);

      expect(find.text(copy.games.round(n: 1)), findsOneWidget);

      await tester.tap(find.text(copy.games.round(n: 2)));
      await tester.pumpAndSettle();

      expect(find.text('opened /g-s?round=2'), findsOneWidget);
    });

    testWidgets('a single-round game looks and opens as it always did', (
      tester,
    ) async {
      await _pump(tester, _card(), games: [_single()]);

      expect(find.textContaining('Round'), findsNothing);

      await tester.tap(find.text(copy.result.whiteWins));
      await tester.pumpAndSettle();

      expect(find.text('opened /g-1'), findsOneWidget);
    });

    testWidgets('an annulled round says so', (tester) async {
      await _pump(
        tester,
        _card(),
        games: [
          profileGameFixture(
            opponent: 'annulledOpp',
            playedAt: DateTime(2026, 8, 10),
            isAnnulled: true,
          ),
        ],
      );

      expect(find.text(copy.result.annulled), findsOneWidget);
      expect(find.text(copy.result.whiteWins), findsNothing);
    });
  });
}
