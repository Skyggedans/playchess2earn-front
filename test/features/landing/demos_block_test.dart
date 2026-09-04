import 'package:fast_immutable_collections/fast_immutable_collections.dart';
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

/// The stand at the width its desktop branches assume.
///
/// Every board the feed carries is also seeded into `liveGameStateProvider`,
/// because the card re-subscribes per game rather than trusting the snapshot it
/// was handed.
Future<void> _pump(
  WidgetTester tester, {
  List<GameState> boards = const [],
  PuzzleDemo? puzzle,
}) async {
  await pumpAtArea(
    tester,
    1100,
    const DemosBlock(onOpenWatch: _noop),
    isScrollable: true,
    scope: (shell) => ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) => Future.value(null)),
        liveGamesProvider.overrideWith((ref) => Stream.value(boards.lock)),
        for (final board in boards)
          liveGameStateProvider(
            board.id!,
          ).overrideWith((ref) => Stream.value(board)),
        chatControllerProvider.overrideWith(_StubChatController.new),
        if (puzzle != null)
          puzzleDemoProvider.overrideWith((ref) => Future.value(puzzle)),
      ],
      child: shell,
    ),
  );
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
Future<void> _openTab(WidgetTester tester, String label) async {
  await tester.tap(find.text(label).first);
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
  });
}
