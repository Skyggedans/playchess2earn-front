import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';
import 'package:playchess2earn/src/features/user/application/profile_games_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/profile_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/recent_game.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_preview.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/games_tab.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/recent_games_card.dart';

import 'profile_fixtures.dart';

const int _userId = 7;

/// Scholar's mate, White's queen on f7 — the board the hover draws.
const String _mateFen =
    'r1bqkb1r/pppp1Qpp/2n2n2/4p3/2B1P3/8/PPPP1PPP/RNB1K1NR b KQkq - 0 4';

/// The profile's games table (EG-814): each row read from the profile
/// owner's side, the mode spelled out, a series folded into one row, and a
/// mini board of the final position on hover or long press.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required List<ProfileGame> games,
  double width = 1500,
  TextDirection direction = .ltr,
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
      key: UniqueKey(),
      overrides: [
        profileGamesProvider(_userId).overrideWith((ref) async => games),
        boardAppearanceProvider.overrideWithValue((
          pieceAssets: cg.PieceSet.cburnettAssets,
          colorScheme: cg.ChessboardColorScheme.brown,
        )),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
          builder: (_, child) =>
              Directionality(textDirection: direction, child: child!),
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

final _surfaces = {'Games tab': _tab, 'Recent games card': _card};

/// A mouse, plugged in and resting over [finder].
Future<TestGesture> _hover(WidgetTester tester, Finder finder) async {
  final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);

  await gesture.addPointer(location: Offset.zero);
  addTearDown(gesture.removePointer);
  await tester.pump();
  await gesture.moveTo(tester.getCenter(finder));
  await tester.pumpAndSettle();

  return gesture;
}

void main() {
  final copy = t.user.profile;
  final at = DateTime(2026, 8, 10);

  for (final MapEntry(key: surface, value: build) in _surfaces.entries) {
    group('the $surface', () {
      testWidgets('reads the result from the profile owner\'s side', (
        tester,
      ) async {
        // The badge is the owner's result whoever is looking: the viewer is
        // not in these games at all. White or black, a win is a win.
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(id: 'w-w', opponent: 'oppA', playedAt: at),
            profileGameFixture(
              id: 'b-w',
              opponent: 'oppB',
              side: .black,
              winnerSide: .black,
              playedAt: at.subtract(const Duration(hours: 1)),
            ),
            profileGameFixture(
              id: 'b-l',
              opponent: 'oppC',
              side: .black,
              winnerSide: .white,
              playedAt: at.subtract(const Duration(hours: 2)),
            ),
            profileGameFixture(
              id: 'w-d',
              opponent: 'oppD',
              winnerSide: null,
              playedAt: at.subtract(const Duration(hours: 3)),
            ),
          ],
        );

        expect(find.byType(GameResultBadge), findsNWidgets(4));
        expect(
          tester
              .widgetList<GameResultBadge>(find.byType(GameResultBadge))
              .map((badge) => badge.result),
          <GameResult>[.win, .win, .loss, .draw],
        );
        expect(find.text(copy.games.badge.win.toUpperCase()), findsNWidgets(2));
        expect(find.text(copy.games.badge.loss.toUpperCase()), findsOneWidget);
        expect(find.text(copy.games.badge.draw.toUpperCase()), findsOneWidget);
      });

      testWidgets('names the opponent once, with title and rating, never the '
          'owner', (tester) async {
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(
              opponent: 'titledOpp',
              opponentTitle: 'FM',
              opponentRating: 2310,
              playedAt: at,
            ),
          ],
        );

        expect(find.text('titledOpp'), findsOneWidget);
        expect(find.text('FM'), findsOneWidget);
        expect(find.text('2310'), findsOneWidget);
        expect(find.text(profileUserFixture().name), findsNothing);
        expect(find.byTooltip(copy.games.playedWhite), findsOneWidget);
      });

      testWidgets('spells the mode out, with moves', (tester) async {
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(
              id: 'blitz',
              opponent: 'blitzOpp',
              moveCount: 34,
              playedAt: at,
            ),
            profileGameFixture(
              id: 'anti',
              opponent: 'antiOpp',
              variant: .antiChess,
              timeBase: 180000,
              playedAt: at.subtract(const Duration(hours: 1)),
            ),
          ],
        );

        expect(
          find.textContaining('Blitz 5+0 · ${copy.games.moves(n: 34)}'),
          findsOneWidget,
        );
        expect(find.textContaining('Antichess 3+0'), findsOneWidget);
      });

      testWidgets('shows the rating change and what the stake did, or Free', (
        tester,
      ) async {
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(
              id: 'won',
              opponent: 'wonOpp',
              money: 9.5,
              ratingDelta: 60,
              playedAt: at,
            ),
            profileGameFixture(
              id: 'lost',
              opponent: 'lostOpp',
              winnerSide: .black,
              money: -5,
              ratingDelta: -12,
              playedAt: at.subtract(const Duration(hours: 1)),
            ),
            profileGameFixture(
              id: 'free',
              opponent: 'freeOpp',
              stake: 0,
              money: 0,
              ratingDelta: 0,
              isRated: false,
              playedAt: at.subtract(const Duration(hours: 2)),
            ),
          ],
        );

        expect(find.text('+\$9.50'), findsOneWidget);
        expect(find.text('−\$5.00'), findsOneWidget);
        expect(find.text(copy.games.free), findsOneWidget);
        expect(find.text('+60'), findsOneWidget);
        expect(find.text('−12'), findsOneWidget);
      });

      testWidgets('dates a recent game relatively, with the full date on '
          'hover', (tester) async {
        final twoHoursAgo = DateTime.now().subtract(const Duration(hours: 2));

        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(opponent: 'recentOpp', playedAt: twoHoursAgo),
          ],
        );

        expect(find.text(copy.games.when.hours(n: 2)), findsOneWidget);
        expect(
          find.byTooltip(appDate('MMM d, y, HH:mm').format(twoHoursAgo)),
          findsOneWidget,
        );
      });

      testWidgets('folds a match into one row with its score, and opens it '
          'to its rounds', (tester) async {
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(
              id: 'g-s',
              opponent: 'seriesOpp',
              winnerSide: null,
              roundNumber: 2,
              roundCount: 2,
              playedAt: at.add(const Duration(minutes: 20)),
            ),
            profileGameFixture(
              id: 'g-s',
              opponent: 'seriesOpp',
              roundCount: 2,
              playedAt: at,
            ),
          ],
        );

        expect(find.text('seriesOpp'), findsOneWidget);
        expect(find.text(copy.games.matchRounds(n: 2)), findsOneWidget);
        expect(find.text('1½–½'), findsOneWidget);
        expect(find.text(copy.games.round(n: 1)), findsNothing);

        await tester.tap(find.byTooltip(copy.games.showRounds));
        await tester.pumpAndSettle();

        expect(find.text(copy.games.round(n: 1)), findsOneWidget);
        expect(find.text(copy.games.round(n: 2)), findsOneWidget);

        await tester.tap(find.text(copy.games.round(n: 2)));
        await tester.pumpAndSettle();

        expect(find.text('opened /g-s?round=2'), findsOneWidget);
      });

      testWidgets('hover shows the final position with the last move, and '
          'how it ended', (tester) async {
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(
              opponent: 'hoverOpp',
              finalFen: _mateFen,
              lastMove: 'h5f7',
              moveCount: 4,
              conclusionReason: .checkmate,
              playedAt: at,
            ),
          ],
        );

        expect(find.byType(cg.StaticChessboard), findsNothing);

        final gesture = await _hover(tester, find.text('hoverOpp'));
        final board = tester.widget<cg.StaticChessboard>(
          find.byType(cg.StaticChessboard),
        );

        expect(board.fen, _mateFen);
        expect(board.lastMove, dc.Move.parse('h5f7'));
        expect(board.orientation, dc.Side.white);
        expect(tester.getSize(find.byType(cg.StaticChessboard)).width, 168);
        expect(
          find.descendant(
            of: find.byType(GamePreviewCard),
            matching: find.textContaining(copy.games.ending.checkmate),
          ),
          findsOneWidget,
        );

        await gesture.moveTo(const Offset(1, 1590));
        await tester.pumpAndSettle();

        expect(find.byType(cg.StaticChessboard), findsNothing);
      });

      testWidgets('and a click still opens the game', (tester) async {
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(
              opponent: 'hoverOpp',
              finalFen: _mateFen,
              playedAt: at,
            ),
          ],
        );

        await _hover(tester, find.text('hoverOpp'));
        // The row, not the opponent's name: the name opens their profile.
        await tester.tap(find.textContaining('Blitz 5+0'), kind: .mouse);
        await tester.pumpAndSettle();

        expect(find.text('opened /g-1'), findsOneWidget);
      });

      testWidgets('on touch, a long press peeks at the board until released', (
        tester,
      ) async {
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(
              opponent: 'touchOpp',
              side: .black,
              winnerSide: .black,
              finalFen: _mateFen,
              playedAt: at,
            ),
          ],
        );

        final touch = await tester.startGesture(
          tester.getCenter(find.text('touchOpp')),
        );

        await tester.pump(kLongPressTimeout + const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        final board = tester.widget<cg.StaticChessboard>(
          find.byType(cg.StaticChessboard),
        );

        expect(board.fen, _mateFen);
        // The owner's own seat at the bottom.
        expect(board.orientation, dc.Side.black);

        await touch.up();
        await tester.pumpAndSettle();

        expect(find.byType(cg.StaticChessboard), findsNothing);
        expect(find.textContaining('opened'), findsNothing);
      });

      testWidgets('a quick tap on touch opens the game with no peek', (
        tester,
      ) async {
        await _pump(
          tester,
          build(),
          games: [
            profileGameFixture(
              opponent: 'touchOpp',
              finalFen: _mateFen,
              playedAt: at,
            ),
          ],
        );

        await tester.tap(find.textContaining('Blitz 5+0'));
        await tester.pump();

        expect(find.byType(cg.StaticChessboard), findsNothing);

        await tester.pumpAndSettle();

        expect(find.text('opened /g-1'), findsOneWidget);
      });

      for (final width in [1440.0, 390.0]) {
        testWidgets('fits at ${width.toInt()}px with long names and a match', (
          tester,
        ) async {
          await _pump(
            tester,
            build(),
            width: width,
            games: [
              profileGameFixture(
                id: 'long',
                opponent: 'a_very_long_opponent_nickname_indeed',
                opponentTitle: 'WGM',
                opponentRating: 2999,
                variant: .kingOfTheHill,
                timeBase: 1800000,
                timeIncrement: 30000,
                moveCount: 120,
                money: -1234.5,
                ratingDelta: -120,
                playedAt: at,
              ),
              profileGameFixture(
                id: 'g-s',
                opponent: 'seriesOpp',
                roundNumber: 2,
                roundCount: 2,
                playedAt: at.subtract(const Duration(hours: 1)),
              ),
              profileGameFixture(
                id: 'g-s',
                opponent: 'seriesOpp',
                roundCount: 2,
                playedAt: at.subtract(const Duration(hours: 2)),
              ),
            ],
          );

          expect(tester.takeException(), isNull);

          final badge = tester.getSize(find.byType(GameResultBadge).first);

          expect(badge.width, greaterThan(20));
          expect(badge.height, greaterThan(10));
          expect(
            tester
                .getSize(find.text('a_very_long_opponent_nickname_indeed'))
                .width,
            greaterThan(20),
          );
        });
      }

      testWidgets('lays out right to left', (tester) async {
        await _pump(
          tester,
          build(),
          direction: .rtl,
          width: 390,
          games: [
            profileGameFixture(
              opponent: 'rtlOpp',
              finalFen: _mateFen,
              playedAt: at,
            ),
          ],
        );

        expect(tester.takeException(), isNull);
        expect(
          tester.getCenter(find.byType(GameResultBadge)).dx,
          greaterThan(tester.getCenter(find.text('rtlOpp')).dx),
        );
      });
    });
  }
}
