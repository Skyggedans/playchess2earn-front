import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/board_position_adapter.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/landing/domain/puzzle_position.dart';
import 'package:playchess2earn/src/features/puzzles/integration/providers.dart';

/// The landing's solve-a-puzzle demo.
///
/// Really solvable: the board offers legal moves and the visitor has to find
/// the key one. It runs on a puzzle fetched from the public demo endpoint,
/// which is the one place a solution is allowed to reach a client — nothing
/// here is rated, scored or paid, so there is nothing to protect.
///
/// The two bundled positions stay as the fallback. A marketing page must render
/// something even when the backend is unreachable, and a visitor should never
/// meet a broken widget as their first impression.
class SolvePuzzleDemo extends HookConsumerWidget {
  const SolvePuzzleDemo({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.landing.demos;
    final fetched = ref.watch(puzzleDemoProvider).asData?.value;
    final index = useState<int>(0);
    final isSolved = useState<bool>(false);
    final isWrong = useState<bool>(false);
    final playedUci = useState<String?>(null);

    final bundled = demoPuzzles[index.value % demoPuzzles.length];
    final fen = fetched?.fen ?? bundled.fen;
    final solution = fetched?.solutionUci.firstOrNull;

    // Without a fetched solution there is nothing to check a move against, so
    // the bundled fallback keeps the original reveal-the-answer behaviour.
    final isInteractive = solution != null && !isSolved.value;

    final boardState = isInteractive
        ? positionStateFromFen(fen)
        : _settledBoard(
            fen: fen,
            bundled: bundled,
            isSolved: isSolved.value,
            hasFetched: fetched != null,
            playedUci: playedUci.value,
          );

    void reset() {
      index.value = index.value + 1;
      isSolved.value = false;
      isWrong.value = false;
      playedUci.value = null;
      ref.invalidate(puzzleDemoProvider);
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 320),
            child: AspectRatio(
              aspectRatio: 1,
              child: RawBoard(
                key: ValueKey('${index.value}-${isSolved.value}-$fen'),
                gameState: boardState,
                isPreview: !isInteractive,
                onMove: isInteractive
                    ? (from, to, uci, {promotion, isDrop}) {
                        if (uci.startsWith(solution.substring(0, 4))) {
                          isSolved.value = true;
                          isWrong.value = false;
                          playedUci.value = uci;
                        } else {
                          isWrong.value = true;
                        }
                      }
                    : null,
              ),
            ),
          ),
        ),
        const SizedBox(height: 14),
        _PuzzleMeta(fetched: fetched),
        const SizedBox(height: 14),
        Row(
          children: [
            Icon(
              isSolved.value
                  ? Icons.check_circle
                  : (isWrong.value ? Icons.close : Icons.bolt),
              size: 16,
              color: isSolved.value
                  ? Palette.green
                  : (isWrong.value ? Palette.red : Palette.yellow),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                isSolved.value
                    ? t.puzzleSolved
                    : (isWrong.value ? t.puzzleWrong : t.puzzlePrompt),
                style: AppText.caption.copyWith(
                  color: isSolved.value
                      ? Palette.green
                      : (isWrong.value ? Palette.red : Palette.inkDim),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        // "Show solution" only makes sense on the bundled fallback, where there
        // is no solution to check a move against. "Another position" is
        // unconditional: a visitor who cannot find the mate must always have a
        // way to the next one, which is exactly what this demo used to lack.
        if (!isSolved.value && solution == null) ...[
          GoldButton(
            expand: true,
            onPressed: () => isSolved.value = true,
            child: Text(t.puzzleShowSolution),
          ),
          const SizedBox(height: 10),
        ],
        GhostButton(
          expand: true,
          onPressed: reset,
          child: Text(t.puzzleAnother),
        ),
        if (isSolved.value) ...[
          const SizedBox(height: 10),
          // Where a convinced visitor is handed over to the real thing.
          GoldButton(
            expand: true,
            onPressed: () => const PuzzlesRoute().go(context),
            child: Text(t.puzzlePlayForMoney),
          ),
        ],
      ],
    );
  }
}

/// The board once it is no longer being solved on.
///
/// A solved fetched puzzle shows the position *after* the winning move, so the
/// board keeps what the visitor found; the bundled fallback has its answer
/// pre-baked as a fen.
GameState _settledBoard({
  required String fen,
  required PuzzlePosition bundled,
  required bool isSolved,
  required bool hasFetched,
  required String? playedUci,
}) {
  if (isSolved && playedUci != null) {
    final played = positionStateAfterUci(fen, playedUci);

    if (played != null) return played;
  }

  return GameState(
    receivedAt: DateTime.fromMillisecondsSinceEpoch(0),
    fen: isSolved && !hasFetched ? bundled.solvedFen : fen,
    isSpectator: true,
  );
}

/// What this particular puzzle is: its theme, and its rating when the server
/// supplied one.
///
/// The mockup carries a third pill naming the mate depth. For a fetched puzzle
/// that would have to be guessed from the solution length, and a guess printed
/// beside a real rating reads as a fact — so the depth is claimed only for the
/// bundled positions, which are known mates in one.
class _PuzzleMeta extends StatelessWidget {
  const _PuzzleMeta({required this._fetched});

  final PuzzleDemo? _fetched;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.demos;
    final fetched = _fetched;

    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        Pill(
          background: Palette.yellowFill12,
          foreground: Palette.yellow,
          child: Text(fetched?.theme ?? t.puzzleBundledTheme),
        ),
        if (fetched != null)
          Pill(child: Text(t.puzzleRating(rating: fetched.rating)))
        else
          Pill(child: Text(t.puzzleLabel)),
      ],
    );
  }
}
