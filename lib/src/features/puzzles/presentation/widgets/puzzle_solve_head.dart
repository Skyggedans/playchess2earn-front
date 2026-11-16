import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_mode_look.dart';

/// The bar above the board: how to leave, what is being played, and what is at
/// stake.
class PuzzleSolveHead extends StatelessWidget {
  const PuzzleSolveHead({
    super.key,
    required this._session,
    required this._onLeave,
  });

  final PuzzleSession _session;
  final VoidCallback _onLeave;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.solve;
    final serve = _session.current;
    final isPaid = _session.stake > 0;

    return Row(
      children: [
        GhostButton(
          onPressed: _onLeave,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          child: Row(
            mainAxisSize: .min,
            children: [
              const Icon(Icons.arrow_back, size: 16),
              const SizedBox(width: 6),
              Text(t.leave),
            ],
          ),
        ),
        Expanded(
          child: Column(
            mainAxisSize: .min,
            children: [
              // `.sh-mode` — the glyph and the mode's own name, never the
              // enum's.
              PuzzleModeLabel(mode: _session.mode),
              if (serve != null) ...[
                const SizedBox(height: 2),
                Text(
                  // A theme is withheld by the server while a staked puzzle is
                  // unsolved — naming the tactic would name the move.
                  '${serve.theme ?? t.tactics} · ${serve.rating}',
                  style: AppText.caption,
                ),
              ],
            ],
          ),
        ),
        if (isPaid)
          Column(
            crossAxisAlignment: .end,
            mainAxisSize: .min,
            children: [
              Text(t.pot.toUpperCase(), style: AppText.captionFaint),
              const SizedBox(height: 2),
              CoinAmount(
                amount: puzzleAmount(_session.pot),
                size: 15,
                color: Palette.yellow,
              ),
            ],
          )
        else
          Pill(
            background: Palette.navy3,
            foreground: Palette.inkDim,
            child: Text(t.practice.toUpperCase()),
          ),
      ],
    );
  }
}
