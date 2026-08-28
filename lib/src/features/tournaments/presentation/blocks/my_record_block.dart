import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/widgets/speed_glyph.dart';

/// The viewer's own tournament record, per speed.
///
/// Counts only completed tournaments: a running arena has no placement yet, and
/// a cancelled one never happened. A player who has never entered one sees
/// nothing at all rather than a grid of zeroes.
class MyRecordBlock extends ConsumerWidget {
  const MyRecordBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.record;
    final record = ref.watch(tournamentRecordProvider).value;

    if (record == null || !record.hasPlayed) return const SizedBox.shrink();

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Row(
            children: [
              const UserAvatar(size: 30),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  record.nickname,
                  style: AppText.bodyBold,
                  overflow: .ellipsis,
                ),
              ),
              Text(t.title, style: AppText.captionFaint),
            ],
          ),
          const SizedBox(height: 16),
          // The totals appear once: as tiles where there is no grid, and as the
          // grid's own Total column where there is. Showing both said every
          // number twice.
          AdaptiveArea(
            at: Breakpoints.phone,
            narrow: (_) => GridView.count(
              crossAxisCount: 2,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              childAspectRatio: 2.6,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              children: [
                _Total(label: t.played, value: '${record.tournaments}'),
                _Total(label: t.points, value: '${record.points}'),
                _Total(label: t.wins, value: '${record.wins}'),
                if (record.earned > 0)
                  _Total(
                    label: t.earned,
                    value: formatMoney(record.earned),
                    tone: Palette.yellow,
                  ),
              ],
            ),
            wide: (_) => record.bySpeed.length > 1
                ? _StatsGrid(record: record)
                : Wrap(
                    spacing: 36,
                    runSpacing: 16,
                    children: [
                      _Total(label: t.played, value: '${record.tournaments}'),
                      _Total(label: t.points, value: '${record.points}'),
                      _Total(label: t.wins, value: '${record.wins}'),
                      if (record.earned > 0)
                        _Total(
                          label: t.earned,
                          value: formatMoney(record.earned),
                          tone: Palette.yellow,
                        ),
                    ],
                  ),
          ),
          if (record.bySpeed.length > 1) ...[
            const SizedBox(height: 18),
            const Divider(color: Palette.line),
            const SizedBox(height: 10),
            Text(t.medianNote, style: AppText.captionFaint),
            const SizedBox(height: 12),
            // Six columns do not survive 390px, so a phone keeps the per-speed
            // list and the grid stays on the wide branch above.
            AdaptiveArea(
              at: Breakpoints.phone,
              narrow: (_) => Column(
                crossAxisAlignment: .stretch,
                children: record.bySpeed
                    .map((it) => _SpeedRow(record: it))
                    .toList(),
              ),
              wide: (_) => const SizedBox.shrink(),
            ),
          ],
        ],
      ),
    );
  }
}

class _Total extends StatelessWidget {
  const _Total({required this.label, required this.value, this.tone});

  final String label;
  final String value;
  final Color? tone;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(label.toUpperCase(), style: AppText.captionFaint),
        const SizedBox(height: 4),
        Text(
          value,
          style: AppText.display.copyWith(
            fontSize: 22,
            color: tone ?? Palette.ink,
          ),
        ),
      ],
    );
  }
}

/// Metrics down the side, speeds across the top, totals in the first column.
class _StatsGrid extends StatelessWidget {
  const _StatsGrid({required this.record});

  final TournamentRecord record;

  /// A median that has not been earned yet prints as a dash rather than a zero,
  /// which would read as a real result.
  static String _median(double? value, {String suffix = ''}) =>
      value == null ? '—' : '${value.round()}$suffix';

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.record;
    final speeds = record.bySpeed;

    final rows = <(String, String, List<String>)>[
      (
        t.played,
        '${record.tournaments}',
        speeds.map((it) => '${it.tournaments}').toList(),
      ),
      (
        t.pointsAvg,
        _median(record.pointsAvg),
        speeds.map((it) => _median(it.pointsAvg)).toList(),
      ),
      (
        t.points,
        '${record.points}',
        speeds.map((it) => '${it.points}').toList(),
      ),
      (
        t.rankAvg,
        _median(record.rankAvgPct, suffix: '%'),
        speeds.map((it) => _median(it.rankAvgPct, suffix: '%')).toList(),
      ),
      // The mockup names four metrics; these two the card already showed, and
      // dropping them to match a drawing would lose real information.
      (t.wins, '${record.wins}', speeds.map((it) => '${it.wins}').toList()),
      if (record.earned > 0)
        (
          t.earned,
          formatMoney(record.earned),
          speeds.map((it) => formatMoney(it.earned)).toList(),
        ),
    ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Row(
          children: [
            const Expanded(flex: 3, child: SizedBox.shrink()),
            Expanded(
              flex: 2,
              child: Text(
                t.total,
                textAlign: .end,
                style: AppText.captionFaint,
              ),
            ),
            for (final speed in speeds)
              Expanded(
                flex: 2,
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SpeedGlyph(speed: speed.speed, size: 14),
                ),
              ),
          ],
        ),
        const SizedBox(height: 8),
        for (final (label, total, cells) in rows)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Text(label, style: AppText.caption),
                ),
                Expanded(
                  flex: 2,
                  child: Text(
                    total,
                    textAlign: .end,
                    style: AppText.captionStrong.copyWith(
                      color: Palette.yellow,
                    ),
                  ),
                ),
                for (final cell in cells)
                  Expanded(
                    flex: 2,
                    child: Text(
                      cell,
                      textAlign: .end,
                      style: AppText.caption,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

class _SpeedRow extends StatelessWidget {
  const _SpeedRow({required this.record});

  final TournamentSpeedRecord record;

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments.record;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          SpeedGlyph(speed: record.speed, size: 14),
          const SizedBox(width: 8),
          Expanded(
            child: Text(record.speed.label(context), style: AppText.caption),
          ),
          Text(
            t.playedShort(count: record.tournaments),
            style: AppText.captionFaint,
          ),
          const SizedBox(width: 14),
          SizedBox(
            width: 56,
            child: Text(
              t.pointsShort(points: record.points),
              textAlign: .end,
              style: AppText.captionStrong,
            ),
          ),
          if (record.earned > 0) ...[
            const SizedBox(width: 12),
            CoinAmount(amount: formatMoney(record.earned), size: 12),
          ],
        ],
      ),
    );
  }
}
