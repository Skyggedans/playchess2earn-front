import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';

/// One puzzle to play while you wait.
///
/// Written for the tournament page, where the gap between your games is dead
/// time the mockup fills with something to do. Deliberately small: a position,
/// a verdict and a way to the next one — a scoreboard here would compete with
/// the tournament's own.
///
/// The landing page grows its own carousel around the same provider and the
/// same move check; that copy predates this one and is the older shape. Worth
/// collapsing into this when the landing block is next touched.
class PuzzleWarmUp extends HookConsumerWidget {
  const PuzzleWarmUp({super.key, this._maxBoardWidth = 260});

  final double _maxBoardWidth;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.puzzles.warmUp;
    final puzzle = ref.watch(puzzleDemoProvider).value;
    final isSolved = useState(false);
    final isWrong = useState(false);
    final streak = useState(0);

    // Nothing to show until a position arrives — and no placeholder board,
    // which would invite a move that could not be checked.
    if (puzzle == null) return const SizedBox.shrink();

    final solution = puzzle.solutionUci.firstOrNull;
    final isPlayable = solution != null && !isSolved.value;

    void next() {
      isSolved.value = false;
      isWrong.value = false;

      ref.invalidate(puzzleDemoProvider);
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              if (streak.value > 0)
                Pill(child: Text('🔥 ${t.streak(count: streak.value)}')),
            ],
          ),
          const SizedBox(height: 12),
          Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: _maxBoardWidth),
              child: AspectRatio(
                aspectRatio: 1,
                child: RawBoard(
                  key: ValueKey('${puzzle.fen}-${isSolved.value}'),
                  gameState: positionStateFromFen(puzzle.fen),
                  isPreview: !isPlayable,
                  onMove: isPlayable
                      ? (from, to, uci, {promotion, isDrop}) {
                          // The solution is a full UCI move; compare only the
                          // squares, so a promotion suffix does not fail a
                          // correct answer.
                          if (uci.startsWith(solution.substring(0, 4))) {
                            isSolved.value = true;
                            isWrong.value = false;
                            streak.value = streak.value + 1;
                          } else {
                            isWrong.value = true;
                            streak.value = 0;
                          }
                        }
                      : null,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(
                switch ((isSolved.value, isWrong.value)) {
                  (true, _) => Icons.check_circle_rounded,
                  (_, true) => Icons.close_rounded,
                  _ => Icons.bolt_rounded,
                },
                size: 16,
                color: switch ((isSolved.value, isWrong.value)) {
                  (true, _) => Palette.green,
                  (_, true) => Palette.red,
                  _ => Palette.yellow,
                },
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  switch ((isSolved.value, isWrong.value)) {
                    (true, _) => t.solved,
                    (_, true) => t.wrong,
                    _ => t.prompt,
                  },
                  style: AppText.caption,
                ),
              ),
              TextButton(
                onPressed: next,
                child: Text(
                  isSolved.value ? t.next : t.skip,
                  style: AppText.captionStrong.copyWith(color: Palette.yellow),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
