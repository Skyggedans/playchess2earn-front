import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/analysis/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/application/chess/final_position.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_round.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_state_extensions.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_ending_text.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/rematch_control.dart';

/// Thin adapter between the game page and the standalone `analysis` feature: it
/// resolves the selected round + cursor ply (so the analysis can be re-pointed
/// to any round) and hands the analysis view the plain inputs it needs, keeping
/// `analysis` independent of `game`.
class AnalysisBlock extends ConsumerWidget {
  const AnalysisBlock({
    super.key,
    required this._gameId,
    this._listMaxHeight = AnalysisView.defaultListMaxHeight,
  });

  final String _gameId;

  /// The most the review takes before it scrolls inside itself — null on a
  /// phone, whose page scrolls it under a small board (EG-806).
  final double? _listMaxHeight;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (gameState == null) {
      return const SizedBox.shrink();
    }

    final cursor = ref.watch(analysisCursorProvider(_gameId));
    final rounds = ref.watch(gameRoundsProvider(_gameId)).value ?? const [];
    final review = watchReviewCursor(ref, _gameId, gameState);
    final round = review.round;

    return AnalysisView(
      gameId: _gameId,
      round: round,
      result: _resultOf(context, gameState, rounds, round),
      // The rematch beside the result it answers, on every tier: the compact
      // bar's full-width row of it pushed the board down (EG-799). The live
      // game's, whichever round the analysis shows — a rematch is of the
      // match, not of one round of it.
      resultActions: gameState.isSpectator || !isRematchable(gameState)
          ? null
          : RematchControl(
              gameId: _gameId,
              gameState: gameState,
              buttonKey: E2eKeys.gameBarRematch,
            ),
      variant: gameState.lobbyGame?.variant,
      viewerSide: _viewerSideOf(gameState, rounds, round),
      // Back to this game, on the round being read, once signed in.
      onSignIn: () => SignInRoute(
        from: GameRoute(_gameId, round: cursor.round).location,
      ).go(context),
      // A review is to be bought per game (EG-807); until it can be, a locked
      // review says so with nothing to tap.
      onUnlock: null,
      listMaxHeight: _listMaxHeight,
      navigation: review.navigation,
    );
  }

  /// The side the viewer played in [selectedRound] — every rematch swaps the
  /// colours (EG-501) — or null for a spectator, for whom there are no
  /// mistakes of their own to learn from (EG-869).
  MoveSide? _viewerSideOf(
    GameState gameState,
    List<GameRound> rounds,
    int selectedRound,
  ) {
    if (gameState.isSpectator) return null;

    final round = rounds.firstWhereOrNull((r) => r.number == selectedRound);

    return switch (gameState.forRound(round).ownSide) {
      .white => .white,
      .black => .black,
      null => null,
    };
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
    final (:isCheckmate, :isStalemate) = finalPositionOf(
      fen,
      gameState.lobbyGame?.variant,
    );
    final isDraw = status == GameStatus.drawn || isStalemate;

    final outcome = isDraw
        ? AnalysisOutcome.draw
        : winner == GameSide.white
        ? AnalysisOutcome.whiteWon
        : winner == GameSide.black
        ? AnalysisOutcome.blackWon
        : AnalysisOutcome.draw;

    // Reuse the game-level ending label by projecting the round onto the state
    // — with the round's own ending, or every earlier round of a series read
    // as ended the way the last one did, and with its own seats, since every
    // rematch swaps the colours (EG-501).
    final played = gameState.forRound(round);

    final endingText = gameEndingLabel(
      context,
      played.copyWith(checkmate: isCheckmate, stalemate: isStalemate),
    );

    // The winner by name, as the mockup's scoreboard has it — from the round's
    // own seats, so an earlier round of a series names who won that one. The
    // colour stands in only for a seat with no name on it.
    final winnerNickname = switch (winner) {
      .white => played.whitePlayerNickname,
      .black => played.blackPlayerNickname,
      null => null,
    };

    final headline = isDraw
        ? l10n.draw
        : winnerNickname != null && winnerNickname.isNotEmpty
        ? l10n.playerWins(nickname: winnerNickname)
        : winner != null
        ? l10n.sideIsVictorious(context: SideContext.values.byName(winner.name))
        : l10n.result.gameOver;

    final (whiteScore, blackScore) = switch (outcome) {
      AnalysisOutcome.whiteWon => ('1', '0'),
      AnalysisOutcome.blackWon => ('0', '1'),
      AnalysisOutcome.draw => ('½', '½'),
    };

    final whitePlayer = played.lobbyGame?.whitePlayer;
    final blackPlayer = played.lobbyGame?.blackPlayer;

    // The game's rating change — the same figure the result popup quotes — is
    // the whole match's, so every round of a series shows what the match did.
    return AnalysisResultInfo(
      whiteNickname: played.whitePlayerNickname,
      blackNickname: played.blackPlayerNickname,
      white: AnalysisPlayerInfo(
        avatarUrl: whitePlayer?.avatarUrl,
        rating: whitePlayer?.rating,
        ratingDelta: played.whiteRatingDelta,
      ),
      black: AnalysisPlayerInfo(
        avatarUrl: blackPlayer?.avatarUrl,
        rating: blackPlayer?.rating,
        ratingDelta: played.blackRatingDelta,
      ),
      whiteScore: whiteScore,
      blackScore: blackScore,
      outcome: outcome,
      headline: headline,
      endingText: endingText,
    );
  }
}

/// Where the review of [gameState] stands: the round it reads, the move on
/// the board (null at the start, or before the analysis is in), and the
/// navigation that moves it — one cursor for the review, its pager and the
/// phone's small board (EG-806). Watches, so it is for a build.
({int round, MoveAnalysis? move, AnalysisNavigation navigation})
watchReviewCursor(WidgetRef ref, String gameId, GameState gameState) {
  final cursor = ref.watch(analysisCursorProvider(gameId));
  final round = cursor.round ?? gameState.currentRoundNumber;
  final analysis = ref.watch(gameAnalysisFeedProvider(gameId, round)).value;

  final moves = analysis != null && analysis.status == GameAnalysisStatus.ready
      ? analysis.moves
      : const <MoveAnalysis>[];

  final moveCount = moves.length;
  final ply = moveCount == 0
      ? 0
      : (cursor.ply ?? moveCount).clamp(1, moveCount);
  final notifier = ref.read(analysisCursorProvider(gameId).notifier);

  void seek(int target) {
    if (moveCount > 0) {
      notifier.go(target.clamp(1, moveCount));
    }
  }

  return (
    round: round,
    move: ply == 0 ? null : moves[ply - 1],
    navigation: AnalysisNavigation(
      currentPly: ply == 0 ? null : ply,
      variation: cursor.variation,
      onExplore: (variation) =>
          ref.read(analysisCursorProvider(gameId).notifier).explore(variation),
      onSeek: seek,
      onFirst: () => seek(1),
      onPrevious: () => seek(ply - 1),
      onNext: () => seek(ply + 1),
      onLast: () => seek(moveCount),
    ),
  );
}
