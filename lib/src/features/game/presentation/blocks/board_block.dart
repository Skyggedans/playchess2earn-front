import 'package:chessground/chessground.dart' as cg;
import 'package:dartchess/dartchess.dart' as dc;
import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/src/core/theme/palette.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/entities.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/controllers/game.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/evaluation_bar.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/raw_board.dart';
import 'package:playchess2earn/src/features/settings/integration/board_appearance.dart';

/// Width reserved to the left of the board for the evaluation bar (bar + gap).
const double _evalBarReserve = 30;

const _startFen = 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR';

/// The evaluation bar / analysis board appear only once the game is finished —
/// during play they would leak engine hints to the players.
bool _isFinished(GameStatus? status) => status?.isFinished ?? false;

class BoardBlock extends ConsumerWidget {
  const BoardBlock({super.key, required this._gameId});

  final String _gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final status = ref.watch(gameStateFeedProvider(_gameId)).value?.status;

    return _isFinished(status)
        ? _AnalysisBoard(gameId: _gameId)
        : _LiveBoard(gameId: _gameId);
  }
}

/// The interactive board during play (and pre-game), driven by the live game
/// state.
class _LiveBoard extends ConsumerWidget {
  const _LiveBoard({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameStateAsync = ref.watch(gameStateSwitcherProvider(gameId));

    return LayoutBuilder(
      builder: (context, constraints) => gameStateAsync.maybeWhen(
        data: (gameState) => SizedBox(
          width: constraints.maxWidth,
          height: constraints.maxWidth,
          child: RawBoard(
            gameState: gameState,
            isFlipped: ref.watch(boardFlippedProvider(gameId)),
            onMove: (from, to, uci, {promotion, isDrop}) => ref
                .read(gameControllerProvider(gameId).notifier)
                .move(from, to, uci, promotion: promotion, isDrop: isDrop),
          ),
        ),
        orElse: () => _BoardFrame(
          size: constraints.maxWidth,
          fen: _startFen,
          child: const Center(child: CircularProgressIndicator()),
        ),
      ),
    );
  }
}

/// The post-game board: a static position viewer driven by the selected round's
/// analysis at the current cursor ply, with the evaluation bar alongside. Pure
/// FEN rendering, so it works for any round without replaying moves.
class _AnalysisBoard extends ConsumerWidget {
  const _AnalysisBoard({required this.gameId});

  final String gameId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(gameId)).value;
    final cursor = ref.watch(analysisCursorProvider(gameId));
    final round = cursor.round ?? gameState?.currentRoundNumber ?? 1;
    final analysis = ref.watch(gameAnalysisFeedProvider(gameId, round)).value;
    final rounds = ref.watch(gameRoundsProvider(gameId)).value ?? const [];

    final moves =
        analysis != null && analysis.status == GameAnalysisStatus.ready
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

    final fen = move?.fen ?? roundFen ?? gameState?.fen ?? _startFen;

    final dc.Side own = gameState?.ownSide == .black ? .black : .white;

    final orientation = ref.watch(boardFlippedProvider(gameId))
        ? own.opposite
        : own;

    final lastMove = _lastMove(move?.uci);

    final evaluation = move == null
        ? null
        : PositionEvaluation(cp: move.cp, mate: move.mate);

    return LayoutBuilder(
      builder: (context, constraints) {
        final boardSize = constraints.maxWidth - _evalBarReserve;

        return SizedBox(
          width: constraints.maxWidth,
          height: boardSize,
          child: Row(
            crossAxisAlignment: .start,
            children: [
              // Switched off means gone, not greyed: the point of the switch
              // is to read the position without a number arguing with you.
              if (ref.watch(engineShownProvider(gameId)))
                EvaluationBar(evaluation: evaluation, height: boardSize)
              else
                const SizedBox(width: _evalBarReserve - 8),
              const SizedBox(width: 8),
              _BoardFrame(
                size: boardSize,
                fen: fen,
                orientation: orientation,
                lastMove: lastMove,
              ),
            ],
          ),
        );
      },
    );
  }

  dc.NormalMove? _lastMove(String? uci) {
    if (uci == null || uci.length < 4) {
      return null;
    }

    return dc.NormalMove(
      from: dc.Square.fromName(uci.substring(0, 2)),
      to: dc.Square.fromName(uci.substring(2, 4)),
    );
  }
}

/// The yellow-framed board square — a static chessground position, optionally
/// overlaid with [child] (e.g. a loading spinner).
class _BoardFrame extends ConsumerWidget {
  const _BoardFrame({
    required this.size,
    required this.fen,
    this.orientation = dc.Side.white,
    this.lastMove,
    this.child,
  });

  final double size;
  final String fen;
  final dc.Side orientation;
  final dc.NormalMove? lastMove;
  final Widget? child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appearance = ref.watch(boardAppearanceProvider);

    final innerRadius = BorderRadius.circular(
      boardCornerRadius - boardBorderWidth,
    );

    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              border: Border.all(
                color: Palette.yellow,
                width: boardBorderWidth,
              ),
              borderRadius: BorderRadius.circular(boardCornerRadius),
            ),
            child: ClipRRect(
              borderRadius: innerRadius,
              child: cg.StaticChessboard(
                size: size - boardBorderWidth * 2,
                orientation: orientation,
                fen: fen,
                lastMove: lastMove,
                settings: cg.StaticChessboardSettings(
                  borderRadius: innerRadius,
                  colorScheme: appearance.colorScheme,
                  pieceAssets: appearance.pieceAssets,
                ),
              ),
            ),
          ),
          if (child != null) Positioned.fill(child: child!),
        ],
      ),
    );
  }
}
