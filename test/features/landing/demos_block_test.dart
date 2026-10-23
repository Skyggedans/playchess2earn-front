import 'dart:async';
import 'dart:io';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/features/chat/application/providers.dart';
import 'package:playchess2earn/src/features/chat/domain/entities/chat_message.dart';
import 'package:playchess2earn/src/features/chat/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/demos_block.dart';
import 'package:playchess2earn/src/features/puzzles/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/watch/integration/blocks.dart';

import '../../support/pump_at.dart';

/// The spectators' room without a socket behind it.
class _StubChatController extends ChatController {
  @override
  Stream<IList<ChatMessage>> build(ChatRoom room) =>
      Stream.value(const IListConst<ChatMessage>([]));
}

GameState _board(String id, {required int stake, int? viewers}) => GameState(
  id: id,
  receivedAt: DateTime(2026, 9, 4),
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  whitePlayerNickname: 'angryswan732',
  blackPlayerNickname: 'kingslayer_x',
  viewers: viewers,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: Money.fromNum(stake, isoCode: 'USDT'),
  ),
);

/// A feed that has subscribed and not answered yet — the first moment of a cold
/// page load. It never emits and never closes, so it leaves no timer behind.
Stream<IList<GameState>> _connecting() =>
    Stream.fromFuture(Completer<IList<GameState>>().future);

/// The stand at the width its desktop branches assume.
///
/// Every board the feed carries is also seeded into `liveGameStateProvider`,
/// because the card re-subscribes per game rather than trusting the snapshot it
/// was handed.
///
/// [feed] replaces the snapshot topic itself, for the states a list of boards
/// cannot express — still connecting, or failed. It is called again on every
/// re-subscribe, which is how a retry is observed.
Future<void> _pump(
  WidgetTester tester, {
  List<GameState> boards = const [],
  Stream<IList<GameState>> Function()? feed,
  PuzzleDemo? puzzle,
  double area = 1100,
}) async {
  await pumpAtArea(
    tester,
    area,
    const DemosBlock(onOpenWatch: _noop),
    isScrollable: true,
    // A failed provider is retried by default, which would leave a pending
    // timer behind and never let the fallback branch settle.
    scope: (shell) => ProviderScope(
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(null)),
        liveGamesProvider.overrideWith(
          (ref) => feed == null ? Stream.value(boards.lock) : feed(),
        ),
        for (final board in boards)
          liveGameStateProvider(
            board.id!,
          ).overrideWith((ref) => Stream.value(board)),
        chatControllerProvider.overrideWith2((_) => _StubChatController()),
        // Always overridden: without one the demo would reach the real endpoint
        // from a widget test. No puzzle means the endpoint is unreachable,
        // which is what puts the bundled fallback on screen.
        puzzleDemoProvider.overrideWith(
          (ref) => puzzle == null
              ? Future.error(const SocketException('offline'))
              : Future.value(puzzle),
        ),
      ],
      child: shell,
    ),
  );

  // The demo provider is a future; one more frame is what turns it into data.
  await tester.pump();
}

void _noop() {}

/// Presses "Find a game at this stake" and lets the search run out.
Future<void> _search(WidgetTester tester) async {
  await tester.tap(find.text('Find a game at this stake'));
  await tester.pump();
  await tester.pump(const Duration(seconds: 1));
}

/// Walks the stand to a tab by its label. The tab strip carries the same words
/// as the frame title, so the first match is the tab.
///
/// Two frames: the first builds the demo, which is when its providers start
/// resolving, and the second is when their values arrive.
Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
  await tester.pump();
  await tester.pump();
}

void main() {
  group('find a game', () {
    testWidgets('an exact match at the chosen stake says so plainly', (
      tester,
    ) async {
      await _pump(tester, boards: [_board('aaaaaaaa', stake: 10)]);

      await _search(tester);

      expect(find.text('A game at 10 USDT is live right now:'), findsOneWidget);
    });

    testWidgets('nothing at your stake gets the closest board, and names it', (
      tester,
    ) async {
      await _pump(
        tester,
        boards: [_board('aaaaaaaa', stake: 50), _board('bbbbbbbb', stake: 25)],
      );

      await _search(tester);

      // 25 is nearer to 10 than 50 is, and the copy has to admit the swap
      // rather than let the visitor assume the board is at their stake.
      expect(
        find.text(
          'Nothing live at 10 USDT right now — '
          'the closest board is at 25 USDT:',
        ),
        findsOneWidget,
      );
    });

    testWidgets('the stake chip is not decoration', (tester) async {
      await _pump(
        tester,
        boards: [_board('aaaaaaaa', stake: 5), _board('bbbbbbbb', stake: 50)],
      );

      await tester.tap(find.text('50'));
      await tester.pump();

      await _search(tester);

      // The feed offers 5 first; picking 50 has to change which board wins.
      expect(find.text('A game at 50 USDT is live right now:'), findsOneWidget);
    });

    testWidgets('a search can be called off', (tester) async {
      await _pump(tester, boards: [_board('aaaaaaaa', stake: 10)]);

      await tester.tap(find.text('Find a game at this stake'));
      await tester.pump();

      expect(find.text('Cancel'), findsOneWidget);

      await tester.tap(find.text('Cancel'));
      await tester.pump();

      // Back where we started, chips and all.
      expect(find.text('Find a game at this stake'), findsOneWidget);
      expect(find.text('Pick a stake (USDT)'), findsOneWidget);
    });

    testWidgets('an empty feed offers a way back, not a dead end', (
      tester,
    ) async {
      await _pump(tester);

      await _search(tester);

      // The regression: isSearching used to be written once and never reset,
      // so this screen had no control left on it at all.
      expect(find.text('No live boards right now'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();

      expect(find.text('Find a game at this stake'), findsOneWidget);
    });

    testWidgets('a feed still connecting is not an empty platform', (
      tester,
    ) async {
      await _pump(tester, feed: _connecting);

      await _search(tester);

      // The regression: `.value ?? []` made a socket that had not answered yet
      // indistinguishable from a platform with no boards on it, so the first
      // moment of every cold load announced an empty platform.
      expect(find.text('Connecting to the live feed\u2026'), findsOneWidget);
      expect(find.text('No live boards right now'), findsNothing);
    });

    testWidgets('a failed feed says so, and the retry re-subscribes', (
      tester,
    ) async {
      final board = _board('aaaaaaaa', stake: 10);
      var attempts = 0;

      await _pump(
        tester,
        boards: [board],
        feed: () {
          attempts++;

          return attempts == 1
              ? Stream.error(const SocketException('offline'))
              : Stream.value([board].lock);
        },
      );

      await _search(tester);

      expect(find.text('Couldn\u2019t reach the live feed.'), findsOneWidget);
      expect(find.text('No live boards right now'), findsNothing);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();

      // Reconnecting is a re-subscribe, so the board the second subscription
      // carries is what the search was asked for in the first place.
      expect(find.text('A game at 10 USDT is live right now:'), findsOneWidget);
    });
  });

  group('watch live', () {
    testWidgets('the demo carries the real spectators room', (tester) async {
      await _pump(tester, boards: [_board('aaaaaaaa', stake: 10)]);

      await _openTab(tester, 'Watch live');

      // The same public room the game page opens, not a scripted feed.
      expect(find.byType(FeaturedChat), findsOneWidget);
      expect(find.text('Live chat'), findsOneWidget);
    });

    testWidgets('the headcount is the landing own line, not a dense card', (
      tester,
    ) async {
      await _pump(
        tester,
        boards: [_board('aaaaaaaa', stake: 10, viewers: 1843)],
      );

      await _openTab(tester, 'Watch live');

      expect(find.text('1.8k watching'), findsOneWidget);

      // Reading the count off the card would have meant switching it to the
      // dense density, which spends this slot on the count instead. The badge
      // still being here is what says we did not.
      expect(find.text('Live →'), findsWidgets);
    });

    testWidgets('no headcount, no claim', (tester) async {
      await _pump(tester, boards: [_board('aaaaaaaa', stake: 10)]);

      await _openTab(tester, 'Watch live');

      // A null count means the frame did not carry one — not that nobody is
      // watching, so there is nothing honest to print.
      expect(find.textContaining('watching'), findsNothing);
    });

    testWidgets('a guest reads the room but is not offered an input', (
      tester,
    ) async {
      await _pump(tester, boards: [_board('aaaaaaaa', stake: 10)]);

      await _openTab(tester, 'Watch live');

      expect(find.byType(ChatInput), findsNothing);
    });

    testWidgets('a feed still connecting has nothing to check back for', (
      tester,
    ) async {
      await _pump(tester, feed: _connecting);

      await _openTab(tester, 'Watch live');

      expect(find.text('Connecting to the live feed\u2026'), findsOneWidget);
      expect(
        find.text('No live boards right now \u2014 check back soon.'),
        findsNothing,
      );
    });

    testWidgets('a failed feed gets the visitor back onto it', (tester) async {
      final board = _board('aaaaaaaa', stake: 10);
      var attempts = 0;

      await _pump(
        tester,
        boards: [board],
        feed: () {
          attempts++;

          return attempts == 1
              ? Stream.error(const SocketException('offline'))
              : Stream.value([board].lock);
        },
      );

      await _openTab(tester, 'Watch live');

      expect(find.text('Couldn\u2019t reach the live feed.'), findsOneWidget);

      await tester.tap(find.text('Try again'));
      await tester.pump();
      await tester.pump();

      expect(find.byType(FeaturedChat), findsOneWidget);
    });

    testWidgets('a quiet platform is still reported as quiet', (tester) async {
      await _pump(tester);

      await _openTab(tester, 'Watch live');

      // The other half of the distinction: an answered feed with no boards on
      // it must not be dressed up as a connection still in progress.
      expect(
        find.text('No live boards right now \u2014 check back soon.'),
        findsOneWidget,
      );
      expect(find.text('Connecting to the live feed\u2026'), findsNothing);
    });
  });

  group('solve a puzzle', () {
    // Ra8# — the first bundled position, so the demo has a real solution to
    // accept without reaching the network.
    const backRank = PuzzleDemo(
      fen: '6k1/5ppp/8/8/8/8/8/R6K w - - 0 1',
      sideToMove: 'WHITE',
      solutionUci: ['a1a8'],
      rating: 1420,
      theme: 'Back-rank mate',
    );

    testWidgets('an unsolved backend puzzle still offers the next one', (
      tester,
    ) async {
      await _pump(tester, puzzle: backRank);

      await _openTab(tester, 'Solve a puzzle');

      // The regression: with a fetched puzzle unsolved, "Show solution" was
      // gated on there being no solution and "Another position" on having
      // solved it, so neither rendered and the tab had no control at all.
      expect(find.text('Another position'), findsOneWidget);
    });

    testWidgets('the pills report the puzzle in front of you', (tester) async {
      await _pump(
        tester,
        puzzle: backRank.copyWith(theme: 'Fork', rating: 1685),
      );

      await _openTab(tester, 'Solve a puzzle');

      expect(find.text('Fork'), findsOneWidget);
      expect(find.text('Rating 1685'), findsOneWidget);

      // The depth is only knowable for the bundled positions, so a fetched
      // puzzle must not be labelled with a guess.
      expect(find.text('Mate in 1'), findsNothing);
    });

    testWidgets('the bundled fallback still names what it is', (tester) async {
      // No override: the provider reaches nothing and collapses to the
      // fallback, which is a known mate in one.
      await _pump(tester);

      await _openTab(tester, 'Solve a puzzle');

      expect(find.text('Back-rank mate'), findsOneWidget);
      expect(find.text('Mate in 1'), findsOneWidget);
      expect(find.text('Show solution'), findsOneWidget);
    });
  });

  group('the tab strip', () {
    testWidgets('each tab carries its glyph', (tester) async {
      await _pump(tester);

      for (final icon in const [
        Icons.search,
        Icons.grid_view_rounded,
        Icons.bolt,
      ]) {
        expect(find.byIcon(icon), findsWidgets, reason: '$icon is missing');
      }
    });

    testWidgets('tapping a tab swaps the demo under it', (tester) async {
      await _pump(tester, boards: [_board('aaaaaaaa', stake: 10)]);

      expect(find.text('Pick a stake (USDT)'), findsOneWidget);

      await _openTab(tester, 'Watch live');

      expect(find.text('Pick a stake (USDT)'), findsNothing);
      expect(find.byType(FeaturedChat), findsOneWidget);
    });

    testWidgets('at phone width the strip drops labels rather than overflow', (
      tester,
    ) async {
      await _pump(tester, area: 380);

      // The glyphs are what keeps every tab reachable once the words go.
      expect(find.byIcon(Icons.search), findsWidgets);
      expect(find.byIcon(Icons.grid_view_rounded), findsOneWidget);
      expect(find.byIcon(Icons.bolt), findsWidgets);

      // "Watch live" survives only as the frame's title, not as a tab label —
      // three labels and three glyphs do not fit a min-width Row here.
      expect(find.text('Watch live'), findsNothing);

      // An overflowing Row paints an exception rather than throwing, so the
      // absence of one is the assertion.
      expect(tester.takeException(), isNull);
    });
  });
}
