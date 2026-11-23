import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/accuracy_table.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/advantage_graph.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_moves.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_status_card.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/coach_card.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/result_board.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

/// The finished-game analysis column: the result scoreboard (available the
/// instant the game ends), the Coach card with the AI recap and the
/// conversation about the game (EG-795), and the engine-derived panels
/// (advantage graph, analysed moves, accuracy), which stream in once the
/// deeper post-game pass completes. Game-specific data is supplied via [result] / [navigation]
/// so this feature stays independent of the game feature.
class AnalysisView extends ConsumerWidget {
  const AnalysisView({
    super.key,
    required this.gameId,
    required this.round,
    required this.result,
    required this.navigation,
    this.resultActions,
    this.variant,
    this.onSignIn,
  });

  final String gameId;
  final int round;
  final AnalysisResultInfo result;
  final AnalysisNavigation navigation;

  /// What the player can do about the result, under the score on its card —
  /// the game's rematch. Null draws the card without a footer.
  final Widget? resultActions;

  /// The rules the engine's moves are read by — null reads them off the FEN.
  final GameVariant? variant;

  /// Takes a signed-out viewer to sign in, to ask the coach — null leaves the
  /// card saying that asking needs it.
  final VoidCallback? onSignIn;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysis = ref.watch(gameAnalysisFeedProvider(gameId, round)).value;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.gap,
      children: [
        ResultBoard(result: result, actions: resultActions),
        CoachCard(
          gameId: gameId,
          round: round,
          moves: analysis?.status == GameAnalysisStatus.ready
              ? analysis!.moves
              : const [],
          onSeek: navigation.onSeek,
          onSignIn: onSignIn,
        ),
        ..._enginePanels(analysis),
      ],
    );
  }

  List<Widget> _enginePanels(GameAnalysis? analysis) {
    if (analysis == null || analysis.status == GameAnalysisStatus.pending) {
      return const [AnalysisStatusCard(isFailed: false)];
    }

    if (analysis.status == GameAnalysisStatus.failed ||
        analysis.moves.isEmpty) {
      return const [AnalysisStatusCard(isFailed: true)];
    }

    return [
      AdvantageGraph(moves: analysis.moves, navigation: navigation),
      AnalysisMoves(
        gameId: gameId,
        analysis: analysis,
        navigation: navigation,
        variant: variant,
      ),
      AccuracyTable(
        result: result,
        white: analysis.white ?? const PlayerAccuracy(),
        black: analysis.black ?? const PlayerAccuracy(),
      ),
    ];
  }
}
