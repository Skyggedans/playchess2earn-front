import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';

/// Solved / win rate / best streak / net earned, all time.
class MyPuzzleStatsBlock extends StatelessWidget {
  const MyPuzzleStatsBlock({super.key, required this._stats});

  final PuzzleStats _stats;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.stats;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            crossAxisAlignment: .end,
            children: [
              Text(t.title, style: AppText.h3),
              const Spacer(),
              Text(t.subtitle, style: AppText.caption),
            ],
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 24,
            runSpacing: 18,
            children: [
              _StatTile(label: t.solved, value: '${_stats.solved}'),
              _StatTile(
                label: t.winRate,
                value: '${_stats.winRatePercent}%',
                accent: Palette.green,
              ),
              _StatTile(label: t.bestStreak, value: '${_stats.bestStreak}'),
              _StatTile(
                label: t.netEarned,
                value: puzzleAmount(_stats.netEarned),
                accent: Palette.yellow,
                isMoney: true,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.label,
    required this.value,
    this.accent,
    this.isMoney = false,
  });

  final String label;
  final String value;
  final Color? accent;
  final bool isMoney;

  @override
  Widget build(BuildContext context) {
    final style = AppText.display.copyWith(fontSize: 24, color: accent);

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        if (isMoney)
          CoinAmount(amount: value, size: 18, color: accent, style: style)
        else
          Text(value, style: style),
        const SizedBox(height: 4),
        Text(label, style: AppText.caption),
      ],
    );
  }
}
