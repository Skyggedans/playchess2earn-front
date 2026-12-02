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
import 'package:playchess2earn/src/features/analysis/presentation/widgets/result_board.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_variant.dart';

/// The finished-game analysis column: the result scoreboard (available the
/// instant the game ends), then the review — the analysed moves with the AI
/// recap at their top and a thread with the coach under any move (EG-806) —
/// and the advantage graph and accuracy, which stream in once the deeper
/// post-game pass completes. Game-specific data is supplied via [result] / [navigation]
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
    this.viewerSide,
    this.onSignIn,
    this.onUnlock,
    this.listMaxHeight = defaultListMaxHeight,
  });

  /// How tall the review grows beside a board that stays in view before it
  /// scrolls on its own.
  static const defaultListMaxHeight = AnalysisMoves.defaultMaxListHeight;

  final String gameId;
  final int round;
  final AnalysisResultInfo result;
  final AnalysisNavigation navigation;

  /// What the player can do about the result, under the score on its card —
  /// the game's rematch. Null draws the card without a footer.
  final Widget? resultActions;

  /// The rules the engine's moves are read by — null reads them off the FEN.
  final GameVariant? variant;

  /// The side the viewer played in this round — null for a spectator. A
  /// player with mistakes or blunders in it is offered to learn from them.
  final MoveSide? viewerSide;

  /// Takes a signed-out viewer to sign in, to ask the coach — null leaves the
  /// card saying that asking needs it.
  final VoidCallback? onSignIn;

  /// Opens more questions to the coach once none are left — null while there
  /// is no way to get them (EG-807).
  final VoidCallback? onUnlock;

  /// The most the review takes before it scrolls inside itself — null for a
  /// page that scrolls it instead.
  final double? listMaxHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final analysis = ref.watch(gameAnalysisFeedProvider(gameId, round)).value;

    return Column(
      crossAxisAlignment: .stretch,
      spacing: AppSpacing.gap,
      children: [
        ResultBoard(result: result, actions: resultActions),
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
      AnalysisMoves(
        gameId: gameId,
        round: round,
        analysis: analysis,
        navigation: navigation,
        variant: variant,
        viewerSide: viewerSide,
        onSignIn: onSignIn,
        onUnlock: onUnlock,
        maxListHeight: listMaxHeight,
      ),
      AdvantageGraph(moves: analysis.moves, navigation: navigation),
      AccuracyTable(
        result: result,
        white: analysis.white ?? const PlayerAccuracy(),
        black: analysis.black ?? const PlayerAccuracy(),
      ),
    ];
  }
}
