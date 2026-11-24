import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/rating_chart_model.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_chart.dart';

/// The three kinds of game, in the order they stack from the bottom up.
enum ActivityKind {
  staked(Palette.yellow),
  rated(Palette.blue),
  casual(Palette.green);

  const ActivityKind(this.color);

  final Color color;

  int of(ActivityBucket bucket) => switch (this) {
    .staked => bucket.staked,
    .rated => bucket.rated,
    .casual => bucket.casual,
  };
}

/// The strip of bars under the rating chart (EG-812): how many games were
/// finished each day — or each week, over the long periods — stacked by kind,
/// so the days of free games show up beside the rated ones.
///
/// Each bar takes a share of the width equal to the days it covers, inside the
/// chart's own insets, so a bar stands under the same day as the chart's
/// point. The insets are the chart's absolute ones, and the bars run left to
/// right in every language for the same reason the chart's axis does.
class RatingActivityStrip extends StatelessWidget {
  const RatingActivityStrip({
    super.key,
    required this.buckets,
    required this.isWeekly,
  });

  static const double height = 30;

  final List<ActivityBucket> buckets;
  final bool isWeekly;

  @override
  Widget build(BuildContext context) {
    final busiest = buckets.fold(0, (m, b) => b.total > m ? b.total : m);

    return Padding(
      padding: const EdgeInsets.only(
        left: RatingChart.insetLeft,
        right: RatingChart.insetRight,
      ),
      child: SizedBox(
        height: height,
        child: Row(
          textDirection: .ltr,
          crossAxisAlignment: .stretch,
          children: buckets
              .map(
                (b) => Expanded(
                  flex: b.days,
                  child: _ActivityBar(
                    key: ValueKey('activity-bar-${_iso(b.start)}'),
                    bucket: b,
                    busiest: busiest,
                    isWeekly: isWeekly,
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
  }
}

String _iso(DateTime day) => day.toIso8601String().substring(0, 10);

class _ActivityBar extends StatelessWidget {
  const _ActivityBar({
    super.key,
    required this.bucket,
    required this.busiest,
    required this.isWeekly,
  });

  final ActivityBucket bucket;
  final int busiest;
  final bool isWeekly;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.chart;
    final date = appDate('MMM d').format(bucket.start);
    final iso = _iso(bucket.start);

    final message = isWeekly
        ? t.weekGames(
            date: date,
            staked: bucket.staked,
            rated: bucket.rated,
            free: bucket.casual,
          )
        : t.dayGames(
            date: date,
            staked: bucket.staked,
            rated: bucket.rated,
            free: bucket.casual,
          );

    return Tooltip(
      message: message,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 0.5),
        child: bucket.total == 0
            ? const Align(
                alignment: .bottomCenter,
                child: SizedBox(
                  height: 1,
                  width: double.infinity,
                  child: ColoredBox(color: Palette.line),
                ),
              )
            : Column(
                mainAxisAlignment: .end,
                crossAxisAlignment: .stretch,
                children: [
                  // Top to bottom, so staked money sits on the baseline.
                  for (final kind in ActivityKind.values.reversed)
                    if (kind.of(bucket) > 0)
                      SizedBox(
                        key: ValueKey('activity-${kind.name}-$iso'),
                        height:
                            RatingActivityStrip.height *
                            kind.of(bucket) /
                            busiest,
                        child: ColoredBox(
                          color: kind.color.withValues(alpha: .85),
                        ),
                      ),
                ],
              ),
      ),
    );
  }
}

/// The strip's key: a swatch and a name per kind.
class ActivityLegend extends StatelessWidget {
  const ActivityLegend({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.chart;

    return Wrap(
      key: const ValueKey('activity-legend'),
      spacing: 12,
      runSpacing: 6,
      children: ActivityKind.values
          .map(
            (kind) => Row(
              mainAxisSize: .min,
              children: [
                Container(
                  width: 9,
                  height: 9,
                  decoration: BoxDecoration(
                    color: kind.color.withValues(alpha: .85),
                    borderRadius: const BorderRadius.all(Radius.circular(2)),
                  ),
                ),
                const SizedBox(width: 6),
                Text(switch (kind) {
                  .staked => t.staked,
                  .rated => t.rated,
                  .casual => t.free,
                }, style: AppText.captionMedium.copyWith(fontSize: 12)),
              ],
            ),
          )
          .toList(),
    );
  }
}
