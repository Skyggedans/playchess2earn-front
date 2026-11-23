import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart'
    show GameAnalysisFeed;
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/analysis_block.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/board_block.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

import '../../support/quiet_coach.dart';

const _gameId = 'g1';

const _afterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';
const _afterF6 = 'rnbqkbnr/ppppp1pp/5p2/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';
const _afterE5Nf3 =
    'rnbqkbnr/pppp1ppp/8/4p3/4P3/5N2/PPPP1PPP/RNBQKB1R b KQkq - 1 2';

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _ReadyAnalysis extends GameAnalysisFeed {
  _ReadyAnalysis(this._analysis);

  final GameAnalysis _analysis;

  @override
  Stream<GameAnalysis> build(String gameId, int round) =>
      Stream.value(_analysis);
}

GameState _finished(GameVariant variant) => GameState(
  receivedAt: DateTime(2026, 11, 23),
  id: _gameId,
  status: .resigned,
  currentRoundNumber: 1,
  whitePlayerNickname: 'alice',
  blackPlayerNickname: 'bob',
  ownSide: .white,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(variant: variant),
);

/// 1. e4 f6? 2. d4, where the engine wanted 1… e5 2. Nf3 Nc6.
const _chess = GameAnalysis(
  status: .ready,
  moves: [
    MoveAnalysis(ply: 1, side: .white, san: 'e4', uci: 'e2e4', fen: _afterE4),
    MoveAnalysis(
      ply: 2,
      side: .black,
      san: 'f6',
      uci: 'f7f6',
      bestMove: 'e7e5',
      pv: ['e7e5', 'g1f3', 'b8c6'],
      cpLoss: 120,
      quality: .mistake,
      fen: _afterF6,
    ),
    MoveAnalysis(
      ply: 3,
      side: .white,
      san: 'd4',
      uci: 'd2d4',
      fen: 'rnbqkbnr/ppppp1pp/5p2/8/3PP3/8/PPP2PPP/RNBQKBNR b KQkq - 0 2',
    ),
  ],
);

Future<ProviderContainer> _pump(
  WidgetTester tester, {
  GameAnalysis analysis = _chess,
  GameVariant variant = .classic,
}) async {
  tester.view.physicalSize = const Size(1000, 2600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        ...quietCoachOverrides(_gameId),
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(_finished(variant))),
        gameRoundsProvider(_gameId).overrideWith((ref) async => const []),
        gameAnalysisFeedProvider(
          _gameId,
          1,
        ).overrideWith(() => _ReadyAnalysis(analysis)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: 900,
                child: Column(
                  children: [
                    BoardBlock(gameId: _gameId),
                    AnalysisBlock(gameId: _gameId),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();

  return ProviderScope.containerOf(tester.element(find.byType(BoardBlock)));
}

cg.StaticChessboard _board(WidgetTester tester) =>
    tester.widget<cg.StaticChessboard>(find.byType(cg.StaticChessboard));

List<(dc.Square, dc.Square)> _arrows(WidgetTester tester) => _board(
  tester,
).shapes.whereType<cg.Arrow>().map((a) => (a.orig, a.dest)).toList();

Finder _lineMove(String label) => find.descendant(
  of: find.byKey(const ValueKey('analysis-best-line')),
  matching: find.text(label),
);

/// "Kxd7 was best" shows where to go: the board turns to the position before
/// the move with the engine's move drawn on it, and the line steps through
/// (EG-796).
void main() {
  testWidgets('the note puts the position before the move on the board with '
      'the best move and the played one drawn', (tester) async {
    await _pump(tester);

    // The game's last move, nothing drawn.
    expect(_board(tester).shapes, isEmpty);

    await tester.tap(find.byKey(const ValueKey('analysis-best-move-2')));
    await tester.pump();

    expect(_board(tester).fen, _afterE4);

    final arrows = _board(tester).shapes.whereType<cg.Arrow>().toList();
    final best = arrows.singleWhere((a) => a.orig == dc.Square.e7);
    final played = arrows.singleWhere((a) => a.orig == dc.Square.f7);

    expect(best.dest, dc.Square.e5);
    expect(played.dest, dc.Square.f6);

    // The played move is the muted one.
    expect(played.color.a, lessThan(best.color.a));
  });

  testWidgets('a move of the line puts the position after it on the board', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(_lineMove('2. Nf3'));
    await tester.pump();

    expect(_board(tester).fen, _afterE5Nf3);
    expect(_arrows(tester), [(dc.Square.g1, dc.Square.f3)]);
  });

  testWidgets('the game controls bring the board back to the game', (
    tester,
  ) async {
    final container = await _pump(tester);

    await tester.tap(_lineMove('Nc6'));
    await tester.pump();

    expect(_arrows(tester), [(dc.Square.b8, dc.Square.c6)]);

    // Off the line by the pager: the next move of the game is the one that was
    // played, f6, after the position the line started from.
    await tester.tap(find.byIcon(Icons.chevron_right));
    await tester.pump();

    expect(_board(tester).fen, _afterF6);
    expect(_board(tester).shapes, isEmpty);

    // And by a move of the game itself.
    await tester.tap(_lineMove('1… e5'));
    await tester.pump();

    expect(_board(tester).shapes, isNotEmpty);

    await tester.tap(find.text('d4'));
    await tester.pump();

    expect(
      _board(tester).fen,
      'rnbqkbnr/ppppp1pp/5p2/8/3PP3/8/PPP2PPP/RNBQKBNR b KQkq - 0 2',
    );
    expect(_board(tester).shapes, isEmpty);
    expect(container.read(analysisCursorProvider(_gameId)).variation, isNull);
  });

  testWidgets('a drop in a crazyhouse line is marked on the square it lands', (
    tester,
  ) async {
    const pocketed =
        'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR[Nn] b KQkq - 0 1';

    await _pump(
      tester,
      variant: .crazyHouse,
      analysis: const GameAnalysis(
        status: .ready,
        moves: [
          MoveAnalysis(ply: 1, side: .white, uci: 'e2e4', fen: pocketed),
          MoveAnalysis(
            ply: 2,
            side: .black,
            uci: 'f7f6',
            bestMove: 'N@e5',
            pv: ['N@e5'],
            quality: .blunder,
            fen:
                'rnbqkbnr/ppppp1pp/5p2/8/4P3/8/PPPP1PPP/RNBQKBNR[Nn] w KQkq - 0 2',
          ),
        ],
      ),
    );

    await tester.tap(_lineMove('1… N@e5'));
    await tester.pump();

    final circles = _board(tester).shapes.whereType<cg.Circle>().toList();

    expect(circles.map((c) => c.orig), [dc.Square.e5]);
    expect(_board(tester).fen, startsWith('rnbqkbnr/pppppppp/8/4n3/4P3/'));
  });
}
