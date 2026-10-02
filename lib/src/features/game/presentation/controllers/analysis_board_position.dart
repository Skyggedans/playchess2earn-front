import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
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

  return (
    fen: move?.fen ?? roundFen ?? gameState?.fen ?? analysisStartFen,
    move: move,
  );
}

/// The side the viewer played in the round the post-game board shows: every
/// rematch swaps the colours (EG-501), so an earlier round may have had them
/// the other way round. The board and the hands beside it turn by it. Null for
/// a spectator.
@riverpod
GameSide? analysisOwnSide(Ref ref, String gameId) {
  final gameState = ref.watch(gameStateFeedProvider(gameId)).value;

  if (gameState == null) return null;

  final cursor = ref.watch(analysisCursorProvider(gameId));
  final number = cursor.round ?? gameState.currentRoundNumber;
  final rounds = ref.watch(gameRoundsProvider(gameId)).value ?? const [];
  final round = rounds.where((r) => r.number == number).firstOrNull;

  return gameState.forRound(round).ownSide;
}
