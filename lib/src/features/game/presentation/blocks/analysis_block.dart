import 'package:collection/collection.dart';
import 'package:dartchess/dartchess.dart';
import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/analysis/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_state_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_ending_text.dart';

/// Thin adapter between the game page and the standalone `analysis` feature: it
/// resolves the selected round + cursor ply (so the analysis can be re-pointed
/// to any round) and hands the analysis view the plain inputs it needs, keeping
/// `analysis` independent of `game`.
class AnalysisBlock extends ConsumerWidget {
  const AnalysisBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (gameState == null) {
      return const SizedBox.shrink();
    }

    final cursor = ref.watch(analysisCursorProvider(_gameId));
    final round = cursor.round ?? gameState.currentRoundNumber;
    final rounds = ref.watch(gameRoundsProvider(_gameId)).value ?? const [];
    final analysis = ref.watch(gameAnalysisFeedProvider(_gameId, round)).value;

    final moveCount =
        analysis != null && analysis.status == GameAnalysisStatus.ready
        ? analysis.moves.length
        : 0;

    final ply = moveCount == 0
        ? 0
        : (cursor.ply ?? moveCount).clamp(1, moveCount);

    final notifier = ref.read(analysisCursorProvider(_gameId).notifier);

    void seek(int target) {
      if (moveCount > 0) {
        notifier.go(target.clamp(1, moveCount));
      }
    }

    return AnalysisView(
      gameId: _gameId,
      round: round,
      result: _resultOf(context, gameState, rounds, round),
      navigation: AnalysisNavigation(
        currentPly: ply == 0 ? null : ply,
        onSeek: seek,
        onFirst: () => seek(1),
        onPrevious: () => seek(ply - 1),
        onNext: () => seek(ply + 1),
        onLast: () => seek(moveCount),
      ),
    );
  }

  /// Builds the result banner for the *selected* round (so it tracks the
  /// round-history dropdown), falling back to the game when the round list isn't
  /// loaded yet. The centre score shows the per-round result (the cumulative
  /// match score lives in the dropdown header).
  AnalysisResultInfo _resultOf(
    BuildContext context,
    GameState gameState,
    List<GameRound> rounds,
    int selectedRound,
  ) {
    final l10n = context.t.game;
    final round = rounds.firstWhereOrNull((r) => r.number == selectedRound);

    final winner = round?.winnerSide ?? gameState.winnerSide;
    final status = round?.status ?? gameState.status;
    final fen = round?.fen ?? gameState.fen;
    final (isCheckmate, isStalemate) = _terminalFlags(fen);
    final isDraw = status == GameStatus.drawn || isStalemate;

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

    // Reuse the game-level ending label by projecting the round onto the state
    // — with the round's own ending, or every earlier round of a series read
    // as ended the way the last one did.
    final endingText = gameEndingLabel(
      context,
      gameState
          .forRound(round)
          .copyWith(checkmate: isCheckmate, stalemate: isStalemate),
    );

    final (whiteScore, blackScore) = switch (outcome) {
      AnalysisOutcome.whiteWon => ('1', '0'),
      AnalysisOutcome.blackWon => ('0', '1'),
      AnalysisOutcome.draw => ('½', '½'),
    };

    return AnalysisResultInfo(
      whiteNickname: gameState.whitePlayerNickname,
      blackNickname: gameState.blackPlayerNickname,
      whiteScore: whiteScore,
      blackScore: blackScore,
      outcome: outcome,
      headline: headline,
      endingText: endingText,
    );
  }

  /// Checkmate / stalemate flags for a position, so a past round's ending text
  /// can be derived from its final FEN (the backend only stores a coarse status).
  (bool, bool) _terminalFlags(String? fen) {
    if (fen == null) {
      return (false, false);
    }
    try {
      final position = Chess.fromSetup(Setup.parseFen(fen));
      return (position.isCheckmate, position.isStalemate);
    } on Object {
      return (false, false);
    }
  }
}
