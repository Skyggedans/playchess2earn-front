import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/puzzle_format.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/panel_head.dart';

/// Solved / win rate / best streak / net earned, all time.
class MyPuzzleStatsBlock extends StatelessWidget {
  const MyPuzzleStatsBlock({super.key, required this._stats});

  final PuzzleStats _stats;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.stats;
    final isPhone = HubFrame.isPhone(context);

    return SurfaceCard(
      padding: HubFrame.panelPadding(context),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          PanelHead(title: t.title, subtitle: t.subtitle),
          const SizedBox(height: 16),
          // `repeat(4, 1fr)`, falling to `1fr 1fr` on the mobile frame — a
          // pinned ladder, not a minimum tile, so the panel never invents a
          // three-across row the design has never had.
          SteppedColumns(
            columns: 4,
            narrower: {Breakpoints.tinyPhone: 2},
            spacing: isPhone ? 10 : 12,
            runSpacing: isPhone ? 10 : 12,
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
    final style = AppText.display.copyWith(fontSize: 26, color: accent);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          if (isMoney)
            CoinAmount(amount: value, size: 18, color: accent, style: style)
          else
            Text(value, style: style),
          const SizedBox(height: 4),
          Text(
            label,
            style: AppText.caption.copyWith(fontSize: 12),
            maxLines: 1,
            overflow: .ellipsis,
          ),
        ],
      ),
    );
  }
}
