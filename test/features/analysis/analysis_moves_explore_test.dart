import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_moves.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

import '../../support/quiet_coach.dart';

const _afterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';
const _afterF6 = 'rnbqkbnr/ppppp1pp/5p2/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';

final _l10n = AppLocale.en.buildSync().analysis;

/// 1. e4 f6?, where the engine wanted 1… e5 2. Nf3 Nc6.
const _analysis = GameAnalysis(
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
  ],
);

Future<List<AnalysisVariation>> _pump(
  WidgetTester tester, {
  GameAnalysis analysis = _analysis,
  AnalysisVariation? variation,
  GameVariant? variant,
}) async {
  final explored = <AnalysisVariation>[];

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      // The summary row asks for the recap.
      overrides: quietCoachOverrides('g1'),
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          home: Scaffold(
            body: AnalysisMoves(
              gameId: 'g1',
              round: 1,
              analysis: analysis,
              variant: variant,
              navigation: AnalysisNavigation(
                currentPly: 1,
                variation: variation,
                onExplore: explored.add,
                onSeek: (_) {},
                onFirst: () {},
                onPrevious: () {},
                onNext: () {},
                onLast: () {},
              ),
            ),
          ),
        ),
      ),
    ),
  );

  return explored;
}

Finder _note() => find.byKey(const ValueKey('analysis-best-move-2'));

Finder _lineMove(String label) => find.descendant(
  of: find.byKey(const ValueKey('analysis-best-line')),
  matching: find.text(label),
);

Finder _lineMoveButton(String label) =>
    find.bySemanticsLabel(_l10n.showLineMove(move: label));

/// The "best was…" note opens the engine's line on the board, and each move
/// of the line steps the board through it (EG-796).
void main() {
  testWidgets('tapping the note shows the position before the move', (
    tester,
  ) async {
    final explored = await _pump(tester);

    await tester.tap(_note());

    expect(explored, [const AnalysisVariation(ply: 2)]);
  });

  testWidgets('each move of the line steps the board that far into it', (
    tester,
  ) async {
    final explored = await _pump(tester);

    expect(_lineMove('1… e5'), findsOneWidget);
    expect(_lineMove('2. Nf3'), findsOneWidget);
    expect(_lineMove('Nc6'), findsOneWidget);

    await tester.tap(_lineMove('1… e5'));
    await tester.tap(_lineMove('Nc6'));

    expect(explored, const [
      AnalysisVariation(ply: 2, step: 1),
      AnalysisVariation(ply: 2, step: 3),
    ]);
  });

  testWidgets('the line reads in the order it is played', (tester) async {
    await _pump(tester);

    double left(String label) => tester.getTopLeft(_lineMove(label)).dx;

    expect(left('1… e5'), lessThan(left('2. Nf3')));
    expect(left('2. Nf3'), lessThan(left('Nc6')));
    expect(tester.getSize(_lineMove('Nc6')).height, greaterThan(0));
  });

  testWidgets('the note and the line moves say what a tap does', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await _pump(tester);

    expect(
      tester.getSemantics(_note()),
      isSemantics(
        label: _l10n.showBestMove(move: 'e5'),
        isButton: true,
        hasTapAction: true,
      ),
    );
    expect(
      tester.getSemantics(_lineMoveButton('2. Nf3')),
      isSemantics(isButton: true, hasTapAction: true),
    );

    handle.dispose();
  });

  testWidgets('a pointer over the note or a line move turns into a hand', (
    tester,
  ) async {
    await _pump(tester);

    bool isClickable(Finder finder) => tester
        .widgetList<MouseRegion>(
          find.ancestor(of: finder, matching: find.byType(MouseRegion)),
        )
        .any((region) => region.cursor == SystemMouseCursors.click);

    expect(
      isClickable(
        find.descendant(of: _note(), matching: find.byType(RichText)),
      ),
      isTrue,
    );
    expect(isClickable(_lineMove('Nc6')), isTrue);
  });

  testWidgets('the line shown on the board is marked, and the game is not', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();

    await _pump(tester, variation: const AnalysisVariation(ply: 2, step: 2));

    expect(
      tester.getSemantics(_lineMoveButton('2. Nf3')),
      isSemantics(isSelected: true),
    );
    expect(
      tester.getSemantics(_lineMoveButton('Nc6')),
      isSemantics(isSelected: false),
    );

    // While the board is off the game, the cursor's move of it is not lit.
    expect(tester.widget<Text>(find.text('e4')).style?.color, Palette.ink);

    handle.dispose();
  });

  testWidgets('a line reads by the rules of the game it was found in', (
    tester,
  ) async {
    // An antichess ending with no king on the board: not a chess position at
    // all, so only the game's own rules read the engine's capture.
    const before = '8/8/8/8/8/8/p7/1R5N b - - 0 30';

    await _pump(
      tester,
      variant: .antiChess,
      analysis: const GameAnalysis(
        status: .ready,
        moves: [
          MoveAnalysis(ply: 1, side: .white, uci: 'b2b1', fen: before),
          MoveAnalysis(
            ply: 2,
            side: .black,
            uci: 'a2a1q',
            bestMove: 'a2b1q',
            pv: ['a2b1q'],
            quality: .blunder,
          ),
        ],
      ),
    );

    expect(
      find.textContaining(_l10n.bestWas(move: 'axb1=Q'), findRichText: true),
      findsOneWidget,
    );
    expect(_lineMove('30… axb1=Q'), findsOneWidget);
  });
}
