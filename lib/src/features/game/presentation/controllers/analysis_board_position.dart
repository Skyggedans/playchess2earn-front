import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/extensions/game_state_extensions.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_side.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'analysis_board_position.g.dart';

/// The start position, for a board with nothing else to show yet.
const analysisStartFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';

/// What the post-game board shows: the selected round's analysed ply under
/// the cursor — its position, and the move that led there — or, until the
/// analysis is ready, the round's last position, or the game's. The board and
/// the hands beside it read it from here, so they show the same ply.
@riverpod
({String fen, MoveAnalysis? move}) analysisBoardPosition(
  Ref ref,
  String gameId,
) {
  final gameState = ref.watch(gameStateFeedProvider(gameId)).value;
  final cursor = ref.watch(analysisCursorProvider(gameId));
  final round = cursor.round ?? gameState?.currentRoundNumber ?? 1;
  final analysis = ref.watch(gameAnalysisFeedProvider(gameId, round)).value;
  final rounds = ref.watch(gameRoundsProvider(gameId)).value ?? const [];

  final moves = analysis != null && analysis.status == .ready
      ? analysis.moves
      : const <MoveAnalysis>[];

  final ply = moves.isEmpty
      ? 0
      : (cursor.ply ?? moves.length).clamp(1, moves.length);

  final move = ply == 0 ? null : moves[ply - 1];
  final roundFen = rounds
      .where((r) => r.number == round)
      .map((r) => r.fen)
      .firstOrNull;

  // On an engine line the position is the line's; the move stays the
  // game's, at the ply the line starts from, so the bar keeps its reading.
  final line = ref.watch(analysisBoardLineProvider(gameId));

  return (
    fen:
        line?.fen ??
        move?.fen ??
        roundFen ??
        gameState?.fen ??
        analysisStartFen,
    move: move,
  );
}

/// The engine line the post-game board shows in place of the game (EG-796):
/// its position, the move to draw on it, and — before the line's first move —
/// the move the game played instead. Null while the board shows the game, or
/// when the line does not read in the game's rules.
@riverpod
VariationBoard? analysisBoardLine(Ref ref, String gameId) {
  final cursor = ref.watch(analysisCursorProvider(gameId));
  final variation = cursor.variation;

  if (variation == null) return null;

  final gameState = ref.watch(gameStateFeedProvider(gameId)).value;
  final round = cursor.round ?? gameState?.currentRoundNumber ?? 1;
  final analysis = ref.watch(gameAnalysisFeedProvider(gameId, round)).value;
  final moves = analysis?.moves ?? const <MoveAnalysis>[];
  final index = variation.ply - 1;

  if (index < 1 || index >= moves.length) return null;

  final move = moves[index];
  final fenBefore = moves[index - 1].fen;
  final line = move.pv ?? [?move.bestMove];

  if (fenBefore == null) return null;

  return variationBoardOf(
    fenBefore: fenBefore,
    line: line,
    step: variation.step,
    played: move.uci,
    variant: gameState?.lobbyGame?.variant,
  );
}

/// The game as everything around the board reads it: the live state while the
/// game runs, and from the moment it ends the state projected onto the round
/// the analysis cursor is on — that round's seats, result and final position.
///
/// Every rematch swaps the colours (EG-501), so the board, the hands beside it
/// and the strips around it all read this one state. Reading the live round
/// instead left the strip under the board on the side the viewer has now while
/// the board faced the side they had in the round being reviewed (EG-569).
@riverpod
GameState? boardGameState(Ref ref, String gameId) {
  final live = ref.watch(gameStateFeedProvider(gameId)).value;

  if (live == null || !(live.status?.isFinished ?? false)) return live;

  final cursor = ref.watch(analysisCursorProvider(gameId));
  final number = cursor.round ?? live.currentRoundNumber;
  final rounds = ref.watch(gameRoundsProvider(gameId)).value ?? const [];

  return live.forRound(rounds.where((r) => r.number == number).firstOrNull);
}

/// The side the viewer played in the round the post-game board shows: every
/// rematch swaps the colours (EG-501), so an earlier round may have had them
/// the other way round. The board and the hands beside it turn by it. Null for
/// a spectator.
@riverpod
GameSide? analysisOwnSide(Ref ref, String gameId) =>
    ref.watch(boardGameStateProvider(gameId))?.ownSide;
