import 'package:chessground/chessground.dart' as cg;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/analysis/integration/widgets.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_moves.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/evaluation_bar.dart';

import 'support/game_page_harness.dart';

final _tabs = AppLocale.en.buildSync().game.tabs;

const _fens = [
  'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1',
  'rnbqkbnr/pppp1ppp/8/4p3/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2',
  'rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 1 2',
  'r1bqkbnr/pppp1ppp/2n5/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R w KQkq - 2 3',
  'r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R b KQkq - 3 3',
  'r1bqkb1r/pppp1ppp/2n2n2/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 4 4',
];

const _sans = ['e4', 'e5', 'Nf3', 'Nc6', 'Bc4', 'Nf6'];

final _analysis = GameAnalysis(
  status: .ready,
  moves: [
    for (final (index, san) in _sans.indexed)
      MoveAnalysis(
        ply: index + 1,
        side: index.isEven ? .white : .black,
        san: san,
        cp: 20,
        fen: _fens[index],
      ),
  ],
);

Future<void> _pump(WidgetTester tester, double width) async {
  await pumpGamePage(
    tester,
    width: width,
    height: 844,
    state: harnessGame(isRecordable: false, status: .resigned),
    analysis: _analysis,
  );

  ProviderScope.containerOf(
    tester.element(find.byType(GamePage)),
  ).read(resultPopupDismissedProvider(harnessGameId).notifier).dismiss();

  await tester.pump(const Duration(milliseconds: 100));
}

Finder _card() => find.byKey(E2eKeys.gameReviewCard);

Finder _sticky() => find.byKey(E2eKeys.gameReviewStickyBoard);

Finder _inCard(Finder finder) => find.descendant(of: _card(), matching: finder);

Finder _inSticky(Finder finder) =>
    find.descendant(of: _sticky(), matching: finder);

/// The FEN the sticky board shows.
String _stickyFen(WidgetTester tester) => tester
    .widget<cg.StaticChessboard>(_inSticky(find.byType(cg.StaticChessboard)))
    .fen;

ScrollPosition _page(WidgetTester tester) => tester
    .state<ScrollableState>(
      find.ancestor(of: _card(), matching: find.byType(Scrollable)).first,
    )
    .position;

Future<void> _scrollReview(WidgetTester tester) async {
  _page(tester).jumpTo(_page(tester).maxScrollExtent);
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 16));
}

/// On a phone a finished game's review is a card of its own under the board,
/// switched between the review and the chat right above what it shows, and
/// read with a small board stuck to the top of the screen once the big one
/// has scrolled away (EG-806).
void main() {
  for (final width in [390.0, 320.0]) {
    testWidgets('$width wide, the review is its own card, 16 to 20 under the '
        'board, with Review and Chat right above its content', (tester) async {
      await _pump(tester, width);

      expect(tester.takeException(), isNull);
      expect(_card(), findsOneWidget);

      final card = tester.getRect(_card());
      final board = tester.getRect(find.byKey(E2eKeys.gameBoardSection));

      expect(card.top - board.bottom, inInclusiveRange(16, 20));
      expect(card.left, greaterThanOrEqualTo(0));
      expect(card.right, lessThanOrEqualTo(width));
      expect(
        find.descendant(
          of: find.byKey(E2eKeys.gameBoardSection),
          matching: find.byType(BoardBlock),
        ),
        findsOneWidget,
      );

      final review = tester.getRect(
        _inCard(find.byKey(E2eKeys.gameReviewTab('review'))),
      );
      final chat = tester.getRect(
        _inCard(find.byKey(E2eKeys.gameReviewTab('chat'))),
      );
      final content = tester.getRect(_inCard(find.byType(AnalysisView)));

      for (final tab in [review, chat]) {
        expect(tab.bottom, lessThanOrEqualTo(content.top));
        expect(content.top - tab.bottom, lessThan(24));
        expect(tab.right, lessThanOrEqualTo(card.right));
        expect(tab.height, greaterThanOrEqualTo(28));
      }
    });
  }

  for (final width in [390.0, 360.0, 320.0]) {
    testWidgets('$width wide, the finished board is one card: the players\' '
        'avatars start where the board does, its insets equal on both '
        'sides, and the evaluation runs under the board', (tester) async {
      await _pump(tester, width);

      expect(tester.takeException(), isNull);

      // Window pixels throughout: getRect, never mixed with getSize.
      final card = tester.getRect(find.byKey(E2eKeys.gameBoardSection));
      final board = tester.getRect(find.byType(BoardBlock));
      final frame = tester.getRect(find.byType(cg.StaticChessboard));

      final avatars = find.descendant(
        of: find.byType(BoardPlayerStrip),
        matching: find.byWidgetPredicate(
          (widget) => widget.runtimeType.toString() == 'TileAvatar',
        ),
      );

      expect(avatars, findsNWidgets(2));

      for (final avatar in avatars.evaluate()) {
        final rect = tester.getRect(find.byWidget(avatar.widget));

        expect(rect.left, closeTo(board.left, 1));
      }

      expect(board.left - card.left, closeTo(card.right - board.right, 1));
      expect(
        frame.width,
        closeTo(board.width, 8),
        reason: 'no column beside the board: the bar runs under it',
      );
      expect(
        find.descendant(
          of: find.byType(BoardBlock),
          matching: find.byType(EvaluationBar),
        ),
        findsOneWidget,
      );
      expect(
        tester
            .getRect(
              find.descendant(
                of: find.byType(BoardBlock),
                matching: find.byType(EvaluationBar),
              ),
            )
            .top,
        greaterThanOrEqualTo(frame.bottom),
      );
    });
  }

  testWidgets('Chat in the card swaps the review for the conversation and '
      'keeps the board above it, and the bottom bar agrees', (tester) async {
    await _pump(tester, 390);

    await tester.tap(find.byKey(E2eKeys.gameReviewTab('chat')));
    await tester.pump(const Duration(milliseconds: 100));

    expect(_inCard(find.byType(ChatBlock)), findsOneWidget);
    expect(find.byType(AnalysisView), findsNothing);
    expect(find.byType(BoardBlock), findsOneWidget);

    await tester.tap(find.text(_tabs.analysis));
    await tester.pump(const Duration(milliseconds: 100));

    expect(_inCard(find.byType(AnalysisView)), findsOneWidget);
    expect(find.byType(ChatBlock), findsNothing);

    // The bottom bar's, under the card's own.
    await tester.tap(find.text(_tabs.chat).last);
    await tester.pump(const Duration(milliseconds: 100));

    expect(_inCard(find.byType(ChatBlock)), findsOneWidget);
    expect(find.byKey(E2eKeys.gameReviewTab('chat')), findsOneWidget);
  });

  for (final width in [390.0, 320.0]) {
    testWidgets('$width wide, scrolled down the review, a small board sticks '
        'to the top with the position on the board, and follows the pager '
        'and the move list', (tester) async {
      await _pump(tester, width);

      expect(_sticky(), findsNothing);
      expect(find.byType(BoardBlock), findsOneWidget);

      await _scrollReview(tester);

      expect(tester.takeException(), isNull);
      expect(_sticky(), findsOneWidget);

      final sticky = tester.getRect(_sticky());
      final viewport = tester.getRect(
        find.ancestor(of: _card(), matching: find.byType(Scrollable)).first,
      );

      expect(sticky.top, closeTo(viewport.top, 1));
      expect(sticky.left, greaterThanOrEqualTo(0));
      expect(sticky.right, lessThanOrEqualTo(width));
      expect(sticky.height, lessThan(viewport.height / 2));

      final miniBoard = tester.getSize(
        _inSticky(find.byType(cg.StaticChessboard)),
      );

      expect(miniBoard.width, greaterThanOrEqualTo(width * 0.3));
      expect(miniBoard.width, lessThanOrEqualTo(width * 0.55));

      // The game's last move is on the board until the cursor moves.
      expect(_stickyFen(tester), _fens[5]);

      await tester.tap(_inSticky(find.byIcon(Icons.chevron_left)));
      await tester.pump(const Duration(milliseconds: 16));

      expect(_stickyFen(tester), _fens[4]);
      expect(_inSticky(find.textContaining('Bc4')), findsOneWidget);

      await tester.tap(_inSticky(find.byIcon(Icons.first_page)));
      await tester.pump(const Duration(milliseconds: 16));

      expect(_stickyFen(tester), _fens[0]);

      tester
          .widget<AnalysisMoves>(find.byType(AnalysisMoves))
          .navigation
          .onSeek(4);
      await tester.pump(const Duration(milliseconds: 16));

      expect(_stickyFen(tester), _fens[3]);
      expect(_sticky(), findsOneWidget, reason: 'still scrolled down');
    });
  }

  testWidgets('a tap on the small board takes the page back up to the big '
      'one', (tester) async {
    await _pump(tester, 390);
    await _scrollReview(tester);

    await tester.tap(_inSticky(find.byKey(E2eKeys.gameReviewStickyBoardTap)));

    for (final _ in Iterable<int>.generate(30)) {
      await tester.pump(const Duration(milliseconds: 20));
    }

    expect(_page(tester).pixels, 0);
    expect(_sticky(), findsNothing);
  });

  testWidgets('wide, the review stays in the side column with no card or '
      'switch of its own', (tester) async {
    await pumpGamePage(
      tester,
      width: 1440,
      state: harnessGame(isRecordable: false, status: .resigned),
      analysis: _analysis,
    );

    expect(find.byType(AnalysisView), findsOneWidget);
    expect(_card(), findsNothing);
    expect(_sticky(), findsNothing);
  });
}
