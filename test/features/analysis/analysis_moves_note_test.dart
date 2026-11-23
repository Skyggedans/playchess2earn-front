import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_moves.dart';

import '../../support/quiet_coach.dart';

const _afterE4 = 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1';
const _afterF6 = 'rnbqkbnr/ppppp1pp/5p2/8/4P3/8/PPPP1PPP/RNBQKBNR w KQkq - 0 2';

const _line = ValueKey('analysis-best-line');

final _analysisL10n = AppLocale.en.buildSync().analysis;

String _note(String move) =>
    '${_analysisL10n.quality.mistake}. ${_analysisL10n.bestWas(move: move)}';

/// 1. e4 f6?, where the engine wanted 1… e5 2. Nf3 Nc6.
GameAnalysis _analysis({
  List<String>? pv = const ['e7e5', 'g1f3', 'b8c6'],
  String? fenAfterE4 = _afterE4,
}) => GameAnalysis(
  status: .ready,
  moves: [
    MoveAnalysis(ply: 1, side: .white, san: 'e4', uci: 'e2e4', fen: fenAfterE4),
    MoveAnalysis(
      ply: 2,
      side: .black,
      san: 'f6',
      uci: 'f7f6',
      bestMove: 'e7e5',
      pv: pv,
      cpLoss: 120,
      quality: .mistake,
      fen: _afterF6,
    ),
  ],
);

Future<void> _pump(WidgetTester tester, GameAnalysis analysis) async {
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
              navigation: AnalysisNavigation(
                currentPly: null,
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
}

Finder _richText(String text) => find.text(text, findRichText: true);

/// The note under a flagged move names the engine's move the way the move list
/// does, and the line it had in mind (EG-773).
void main() {
  testWidgets('the best move reads as SAN, not as the engine wrote it', (
    tester,
  ) async {
    await _pump(tester, _analysis());

    expect(_richText(_note('e5')), findsOneWidget);
    expect(find.textContaining('e7e5', findRichText: true), findsNothing);
  });

  testWidgets('the best line sits under the note in numbered SAN', (
    tester,
  ) async {
    await _pump(tester, _analysis());

    // One tappable label per move of the line (EG-796), read in its order.
    final labels = tester
        .widgetList<Text>(
          find.descendant(of: find.byKey(_line), matching: find.byType(Text)),
        )
        .map((text) => text.data)
        .toList();

    expect(labels.join(' '), '1… e5 2. Nf3 Nc6');
    expect(tester.getSize(find.byKey(_line)).height, greaterThan(0));
    expect(
      tester.getTopLeft(find.byKey(_line)).dy,
      greaterThan(tester.getTopLeft(_richText(_note('e5'))).dy),
    );
  });

  testWidgets('a move without a line shows none', (tester) async {
    await _pump(tester, _analysis(pv: null));

    expect(_richText(_note('e5')), findsOneWidget);
    expect(find.byKey(_line), findsNothing);
  });

  testWidgets('without the position before it the engine move is still named', (
    tester,
  ) async {
    await _pump(tester, _analysis(fenAfterE4: null));

    expect(_richText(_note('e7e5')), findsOneWidget);
    expect(find.byKey(_line), findsNothing);
  });
}
