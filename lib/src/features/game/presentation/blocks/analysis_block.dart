import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:flutter/widgets.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/analysis/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_ending_text.dart';

/// Thin adapter between the game page and the standalone `analysis` feature: it
/// reads game state + the board move-navigator and hands the analysis view the
/// plain inputs it needs, keeping `analysis` independent of `game`.
class AnalysisBlock extends ConsumerWidget {
  const AnalysisBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (gameState == null) {
      return const SizedBox.shrink();
    }

    final currentPly = ref
        .watch(gameStateSwitcherProvider(_gameId))
        .value
        ?.lastMove
        ?.number;
    final history = ref.read(gameHistoryControllerProvider(_gameId).notifier);

    return AnalysisView(
      gameId: _gameId,
      result: _resultOf(context, gameState),
      navigation: AnalysisNavigation(
        currentPly: currentPly,
        onSeek: history.go,
        onFirst: history.first,
        onPrevious: history.previous,
        onNext: history.next,
        onLast: history.last,
      ),
    );
  }

  AnalysisResultInfo _resultOf(BuildContext context, GameState gameState) {
    final l10n = context.t.game;
    final winner = gameState.winnerSide;
    final isDraw = gameState.status == GameStatus.drawn || gameState.stalemate;

    final outcome = isDraw
        ? AnalysisOutcome.draw
        : winner == GameSide.white
        ? AnalysisOutcome.whiteWon
        : winner == GameSide.black
        ? AnalysisOutcome.blackWon
        : AnalysisOutcome.draw;

    final headline = isDraw
        ? l10n.draw
        : winner != null
        ? l10n.sideIsVictorious(context: SideContext.values.byName(winner.name))
        : l10n.result.gameOver;

    return AnalysisResultInfo(
      whiteNickname: gameState.whitePlayerNickname,
      blackNickname: gameState.blackPlayerNickname,
      whiteScore: gameState.whitePlayerScore,
      blackScore: gameState.blackPlayerScore,
      outcome: outcome,
      headline: headline,
      endingText: gameEndingLabel(context, gameState),
    );
  }
}
