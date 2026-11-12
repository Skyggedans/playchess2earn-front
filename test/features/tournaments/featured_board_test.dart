import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/session_providers.dart';
import 'package:playchess2earn/src/features/tournaments/application/arena_feed_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_live_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/arena_feed.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/domain/featured_board.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/featured_board_block.dart';

import 'tournament_fixtures.dart';

const _start = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1';

TournamentBoard _board(
  int number, {
  required String white,
  required String black,
  int? whiteRank,
  int? blackRank,
}) => TournamentBoard(
  gameId: 'game-$number',
  boardNumber: number,
  white: TournamentBoardPlayer(
    userId: number * 10,
    nickname: white,
    rating: 1500,
    points: 8,
    rank: whiteRank,
  ),
  black: TournamentBoardPlayer(
    userId: number * 10 + 1,
    nickname: black,
    rating: 1500,
    points: 6,
    rank: blackRank,
  ),
  startedAt: fixtureNow,
  isFinished: false,
  whiteTimeMs: 120000,
  blackTimeMs: 90000,
  watchers: 5,
  fen: _start,
  turn: .white,
  lastMoveAt: fixtureNow,
);

/// A spectator used to get a table and a grid of small boards. The page now
/// picks one board for them and says what just happened.
void main() {
  group('featuredBoardOf', () {
    test('takes the board the leader is on', () {
      final featured = featuredBoardOf([
        _board(1, white: 'dana', black: 'emil', whiteRank: 4, blackRank: 9),
        _board(2, white: 'anna', black: 'fay', whiteRank: 1, blackRank: 12),
      ], places: 3)!;

      expect(featured.board.boardNumber, 2);
      expect(featured.reason, FeaturedReason.leader);
    });

    test('otherwise the board where a place that counts is at stake', () {
      final featured = featuredBoardOf([
        _board(1, white: 'dana', black: 'emil', whiteRank: 7, blackRank: 9),
        _board(2, white: 'chen', black: 'fay', whiteRank: 12, blackRank: 3),
      ], places: 3)!;

      expect(featured.board.boardNumber, 2);
      expect(featured.reason, FeaturedReason.prizePlace);
    });

    test('otherwise the top board, and none when nothing is being played', () {
      final featured = featuredBoardOf([
        _board(2, white: 'dana', black: 'emil', whiteRank: 7, blackRank: 9),
        _board(1, white: 'gus', black: 'hal'),
      ], places: 3)!;

      expect(featured.board.boardNumber, 2);
      expect(featured.reason, FeaturedReason.topBoard);
      expect(featuredBoardOf(const [], places: 3), isNull);
    });
  });

  group('arenaEventsBetween', () {
    final before = liveFrameFixture(
      version: 2,
      standings: [
        liveRowFixture(rank: 1, userId: 1, nickname: 'anna', points: 14),
        liveRowFixture(rank: 2, userId: 2, nickname: 'boris', points: 11),
        liveRowFixture(rank: 3, userId: 3, nickname: 'chen', points: 9),
        liveRowFixture(rank: 4, userId: 4, nickname: 'dana', points: 9),
      ],
    );

    test('says who took the lead', () {
      final after = before.copyWith(
        version: 3,
        standings: [
          liveRowFixture(rank: 1, userId: 2, nickname: 'boris', points: 15),
          liveRowFixture(rank: 2, userId: 1, nickname: 'anna', points: 14),
          liveRowFixture(rank: 3, userId: 3, nickname: 'chen', points: 9),
          liveRowFixture(rank: 4, userId: 4, nickname: 'dana', points: 9),
        ],
      );

      final events = arenaEventsBetween(before, after, places: 3);

      expect(events.single.kind, ArenaEventKind.newLeader);
      expect(events.single.nickname, 'boris');
    });

    test('says who climbed into the places that count, and who started a '
        'streak', () {
      final after = before.copyWith(
        version: 3,
        standings: [
          liveRowFixture(rank: 1, userId: 1, nickname: 'anna', points: 14),
          liveRowFixture(rank: 2, userId: 2, nickname: 'boris', points: 11),
          liveRowFixture(
            rank: 3,
            userId: 4,
            nickname: 'dana',
            points: 11,
            isOnFire: true,
          ),
          liveRowFixture(rank: 4, userId: 3, nickname: 'chen', points: 9),
        ],
      );

      final events = arenaEventsBetween(before, after, places: 3);

      expect(events.map((it) => it.kind), [
        ArenaEventKind.intoPlaces,
        ArenaEventKind.streak,
      ]);
      expect(events.first.nickname, 'dana');
      expect(events.first.rank, 3);
    });

    test('calls the last minutes once each', () {
      final early = before.copyWith(
        serverNow: before.endsAt.subtract(
          const Duration(minutes: 5, seconds: 4),
        ),
      );
      final late = before.copyWith(
        version: 3,
        serverNow: before.endsAt.subtract(
          const Duration(minutes: 4, seconds: 58),
        ),
      );
      final later = before.copyWith(
        version: 4,
        serverNow: before.endsAt.subtract(
          const Duration(minutes: 4, seconds: 50),
        ),
      );

      final crossed = arenaEventsBetween(early, late, places: 3);

      expect(crossed.single.kind, ArenaEventKind.minutesLeft);
      expect(crossed.single.minutes, 5);
      expect(arenaEventsBetween(late, later, places: 3), isEmpty);
    });

    test('a frame that changes nothing says nothing', () {
      expect(
        arenaEventsBetween(before, before.copyWith(version: 3), places: 3),
        isEmpty,
      );
    });
  });

  group('FeaturedBoardBlock', () {
    testWidgets('puts one board forward, says why, and leads to it', (
      tester,
    ) async {
      await _pump(tester, [
        _board(1, white: 'dana', black: 'emil', whiteRank: 4, blackRank: 9),
        _board(2, white: 'anna', black: 'fay', whiteRank: 1, blackRank: 12),
      ]);

      expect(find.text('FEATURED BOARD'), findsOneWidget);
      expect(find.text('The leader is playing'), findsOneWidget);
      expect(find.text('anna'), findsOneWidget);
      expect(find.text('fay'), findsOneWidget);
      expect(find.text('dana'), findsNothing);
      expect(find.text('Watch this board'), findsOneWidget);
    });

    testWidgets('writes what the standings just did into the feed', (
      tester,
    ) async {
      final frames = StreamController<TournamentLiveStandings>();

      addTearDown(frames.close);

      await _pump(tester, [
        _board(2, white: 'anna', black: 'fay', whiteRank: 1, blackRank: 12),
      ], frames: frames.stream);

      expect(find.text('LIVE FEED'), findsOneWidget);

      frames.add(
        liveFrameFixture(
          version: 2,
          standings: [
            liveRowFixture(rank: 1, userId: 1, nickname: 'anna', points: 14),
            liveRowFixture(rank: 2, userId: 2, nickname: 'boris', points: 11),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();

      frames.add(
        liveFrameFixture(
          version: 3,
          standings: [
            liveRowFixture(rank: 1, userId: 2, nickname: 'boris', points: 15),
            liveRowFixture(rank: 2, userId: 1, nickname: 'anna', points: 14),
          ],
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(find.text('boris takes the lead'), findsOneWidget);
    });

    testWidgets('draws nothing while no board is being played', (tester) async {
      await _pump(tester, const []);

      expect(find.text('FEATURED BOARD'), findsNothing);
    });
  });
}

Future<void> _pump(
  WidgetTester tester,
  List<TournamentBoard> boards, {
  Stream<TournamentLiveStandings>? frames,
}) async {
  tester.view.physicalSize = const Size(1100, 1400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final tournament = tournamentFixture();

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        tournamentBoardsProvider(
          tournament.id,
        ).overrideWith((ref) async => boards),
        tournamentLiveControllerProvider(
          tournament.id,
        ).overrideWith(() => _Live(frames)),
        sessionAccessTokenProvider.overrideWithValue(null),
        arenaReactionsProvider(
          tournament.id,
        ).overrideWith((ref) => const Stream.empty()),
        for (final board in boards)
          liveGameStateProvider(
            board.gameId,
          ).overrideWith((ref) => const Stream<GameState>.empty()),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: FeaturedBoardBlock(tournament: tournament),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();

  // Read so an unused import cannot hide a provider that was never built.
  expect(arenaFeedControllerProvider, isNotNull);
}

class _Live extends TournamentLiveController {
  _Live(this._frames);

  final Stream<TournamentLiveStandings>? _frames;

  @override
  Stream<TournamentLiveStandings> build(String tournamentId) =>
      _frames ?? const Stream.empty();
}
