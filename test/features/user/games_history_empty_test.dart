import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_speed_class.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';
import 'profile_fixtures.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/recent_games_card.dart';

const int _userId = 7;

/// One finished game — a loss, so a "Wins" filter matches nothing.
ProfileGame _loss() => ProfileGame(
  id: 'g-1',
  variant: GameVariant.classic,
  speed: GameSpeedClass.blitz,
  timeBase: 300000,
  timeIncrement: 0,
  opponentNickname: 'qwerty56',
  opponentRating: 1300,
  side: GameSide.white,
  winnerSide: GameSide.black,
  ratingDelta: -8,
  stake: 10,
  money: -10,
  playedAt: DateTime(2026, 8, 20),
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required List<ProfileGame> games,
  bool isBroken = false,
}) async {
  // Wide enough that the sortable header's own columns are not squeezed --
  // that Row is pre-existing and unrelated to what is under test here.
  await tester.binding.setSurfaceSize(const Size(1500, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      // Riverpod retries a failed provider by default, which flips it straight
      // back to loading -- so the error branch under test would never render.
      retry: (retryCount, error) => null,
      overrides: [
        profileGamesProvider(_userId).overrideWith(
          (ref) => isBroken
              ? Future<List<ProfileGame>>.error(Exception('boom'))
              : Future.value(games),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: child)),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

void main() {
  final copy = t.user.profile;

  group('the Games tab', () {
    /// The regression this whole change exists for. An account that has never
    /// played used to be told "No games match these filters" — blaming filters
    /// it had never touched for an emptiness that was simply the truth.
    testWidgets('an account with no games is not blamed on filters', (
      tester,
    ) async {
      await _pump(
        tester,
        GamesTab(user: profileUserFixture(), userId: _userId),
        games: const [],
      );

      expect(find.text(copy.games.empty), findsOneWidget);
      expect(find.text(copy.games.noMatch), findsNothing);
    });

    /// Nothing to filter, sort, search or page through. A toolbar over an empty
    /// table is furniture, not function.
    testWidgets('an empty history draws no filter chrome', (tester) async {
      await _pump(
        tester,
        GamesTab(user: profileUserFixture(), userId: _userId),
        games: const [],
      );

      expect(find.text(copy.games.filterWins), findsNothing);
      expect(find.text(copy.actions.downloadPgn), findsNothing);
    });

    testWidgets('an empty history offers a way to start one', (tester) async {
      await _pump(
        tester,
        GamesTab(user: profileUserFixture(), userId: _userId),
        games: const [],
      );

      expect(find.text(copy.games.emptyCta), findsOneWidget);
    });

    testWidgets('a filter that hides every row says so, and is reversible', (
      tester,
    ) async {
      await _pump(
        tester,
        GamesTab(user: profileUserFixture(), userId: _userId),
        games: [_loss()],
      );

      expect(find.text('qwerty56'), findsOneWidget);

      await tester.tap(find.text(copy.games.filterWins));
      await tester.pump();

      expect(find.text(copy.games.noMatch), findsOneWidget);
      expect(
        find.text(copy.games.empty),
        findsNothing,
        reason: 'the account HAS games — only the filter is empty',
      );
      // The chrome stays: it is what the viewer has to undo.
      expect(find.text(copy.games.filterWins), findsOneWidget);

      await tester.tap(find.text(copy.games.clearFilters));
      await tester.pump();

      expect(find.text('qwerty56'), findsOneWidget);
      expect(find.text(copy.games.noMatch), findsNothing);
    });

    testWidgets('a broken load says so instead of claiming an empty history', (
      tester,
    ) async {
      await _pump(
        tester,
        GamesTab(user: profileUserFixture(), userId: _userId),
        games: const [],
        isBroken: true,
      );

      expect(find.text(copy.games.cantLoad), findsOneWidget);
      expect(find.text(copy.games.empty), findsNothing);
    });
  });

  group('the Recent games card', () {
    testWidgets('an empty history explains itself and offers a way out', (
      tester,
    ) async {
      await _pump(
        tester,
        RecentGamesCard(
          user: profileUserFixture(),
          userId: _userId,
          onSeeAll: () {},
        ),
        games: const [],
      );

      expect(find.text(copy.recentGames.empty), findsOneWidget);
      expect(find.text(copy.recentGames.emptySub), findsOneWidget);
      expect(find.text(copy.recentGames.emptyCta), findsOneWidget);
    });

    /// These two used to be the same grey line, so a failed request confidently
    /// told people they had never played a game.
    testWidgets('a broken load is distinguishable from an empty one', (
      tester,
    ) async {
      await _pump(
        tester,
        RecentGamesCard(
          user: profileUserFixture(),
          userId: _userId,
          onSeeAll: () {},
        ),
        games: const [],
        isBroken: true,
      );

      expect(find.text(copy.recentGames.cantLoad), findsOneWidget);
      expect(find.text(copy.recentGames.retry), findsOneWidget);
      expect(find.text(copy.recentGames.empty), findsNothing);
    });

    testWidgets('a history that loaded shows the games, not an empty state', (
      tester,
    ) async {
      await _pump(
        tester,
        RecentGamesCard(
          user: profileUserFixture(),
          userId: _userId,
          onSeeAll: () {},
        ),
        games: [_loss()],
      );

      expect(find.byType(EmptyState), findsNothing);
      expect(find.text('qwerty56'), findsOneWidget);
    });
  });
}
