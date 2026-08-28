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
          // On a phone the mockup turns the totals into a grid of equal tiles
          // rather than a wrap that leaves a ragged last row.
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
            wide: (_) => Wrap(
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
            ...record.bySpeed.map((it) => _SpeedRow(record: it)),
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
