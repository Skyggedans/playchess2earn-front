import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/analysis/integration/application.dart';
import 'package:playchess2earn/src/features/analysis/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/analysis_block.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/board_block.dart';

/// The small board a phone keeps at the top of a finished game's review once
/// the big one has scrolled away (EG-806): the position under the review's
/// cursor with the engine's arrows, the move it is at and the pager, so the
/// move being talked over stays in sight. A tap on the board takes the page
/// back up to the big one.
class ReviewStickyBoard extends ConsumerWidget {
  const ReviewStickyBoard({
    super.key,
    required this._gameId,
    required this._onBackToBoard,
  });

  /// The small board's share of the strip's width.
  static const _boardShare = 0.48;

  final String _gameId;
  final VoidCallback _onBackToBoard;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final gameState = ref.watch(gameStateFeedProvider(_gameId)).value;

    if (gameState == null) return const SizedBox.shrink();

    final (:move, :navigation, round: _) = watchReviewCursor(
      ref,
      _gameId,
      gameState,
    );

    return Container(
      key: E2eKeys.gameReviewStickyBoard,
      padding: const EdgeInsetsDirectional.fromSTEB(8, 8, 8, 8),
      decoration: BoxDecoration(
        color: Palette.navy2,
        border: Border.all(color: Palette.lineStrong),
        borderRadius: AppRadii.brMd,
        boxShadow: const [
          BoxShadow(
            color: Colors.black54,
            blurRadius: 12,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) => Row(
          crossAxisAlignment: .start,
          spacing: 10,
          children: [
            SizedBox(
              width: constraints.maxWidth * _boardShare,
              child: Semantics(
                button: true,
                label: context.t.analysis.backToBoard,
                child: GestureDetector(
                  key: E2eKeys.gameReviewStickyBoardTap,
                  behavior: .opaque,
                  onTap: _onBackToBoard,
                  child: BoardBlock(gameId: _gameId, isEvalBarUnder: true),
                ),
              ),
            ),
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 8,
                children: [
                  Text(
                    move == null ? '' : _labelOf(move),
                    maxLines: 1,
                    overflow: .ellipsis,
                    style: context.appText.algebraic.copyWith(
                      fontSize: 13,
                      fontWeight: .w700,
                      color: Palette.ink,
                    ),
                  ),
                  FittedBox(
                    fit: .scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: AnalysisNavBar(
                      onFirst: navigation.onFirst,
                      onPrevious: navigation.onPrevious,
                      onNext: navigation.onNext,
                      onLast: navigation.onLast,
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _onBackToBoard,
                    style: TextButton.styleFrom(
                      foregroundColor: Palette.inkDim,
                      visualDensity: .compact,
                      padding: const EdgeInsets.symmetric(horizontal: 4),
                    ),
                    icon: const Icon(Icons.vertical_align_top, size: 16),
                    label: Text(
                      context.t.analysis.backToBoard,
                      maxLines: 2,
                      style: AppText.captionFaint,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// `12. Nf3`, `12... Nxe4`.
  String _labelOf(MoveAnalysis move) {
    final number = (move.ply + 1) ~/ 2;
    final dots = move.side == .black ? '...' : '.';

    return '$number$dots ${move.san ?? move.uci ?? ''}';
  }
}
