import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';

/// What a right move earns, drawn over the board: the points flying up
/// (`.pts-flash`) and, once the puzzle is done, the `Solved!` stamp.
///
/// Transient by design — keyed by the verdict it shows, it plays once and fades,
/// so it never sits over the next puzzle the server has already served. A wrong
/// move draws nothing here; the board shakes instead.
class PuzzleMoveFeedback extends HookWidget {
  const PuzzleMoveFeedback({
    super.key,
    required this._result,
    required this._accent,
  });

  final PuzzleMoveResult _result;
  final Color _accent;

  static const _duration = Duration(milliseconds: 1200);

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(duration: _duration);

    useEffect(() {
      controller.forward();

      return null;
    }, const []);

    if (!_result.isCorrect) return const SizedBox.shrink();

    final hasPoints = _result.points > 0;

    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final t = controller.value;

        // Fly up and fade over the first ~60%, as `ptsFly` does in 0.7 s.
        final flight = (t / .6).clamp(0.0, 1.0);
        final flashOpacity = flight < .3 ? flight / .3 : 1 - (flight - .3) / .7;

        // The stamp pops in and holds, then lets go at the very end.
        final stampOpacity = t < .85 ? 1.0 : 1 - (t - .85) / .15;

        return Stack(
          children: [
            if (hasPoints)
              Align(
                alignment: const Alignment(0, -.6),
                child: Transform.translate(
                  offset: Offset(0, 10 - 70 * flight),
                  child: Opacity(
                    opacity: flashOpacity.clamp(0.0, 1.0),
                    child: Text(
                      '+${_result.points}',
                      style: AppText.display.copyWith(
                        fontSize: 64,
                        color: _accent,
                        shadows: const [
                          Shadow(color: Palette.overlayScrim, blurRadius: 20),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            if (_result.isSolved)
              Center(
                child: Opacity(
                  opacity: stampOpacity.clamp(0.0, 1.0),
                  child: _SolvedStamp(
                    scale: Curves.easeOutBack.transform(
                      (t / .2).clamp(0.0, 1.0),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// `.solved-stamp` — a green plate across the middle of the board.
class _SolvedStamp extends StatelessWidget {
  const _SolvedStamp({required this.scale});

  final double scale;

  @override
  Widget build(BuildContext context) {
    return Transform.scale(
      scale: .6 + .4 * scale,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: Palette.green.withValues(alpha: .92),
          borderRadius: AppRadii.brXl,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 34, vertical: 10),
          child: Text(
            context.t.puzzles.solve.solved,
            style: AppText.display.copyWith(fontSize: 40, color: Palette.navy1),
          ),
        ),
      ),
    );
  }
}
