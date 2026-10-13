import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/opens_week_chart.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/reach_figure.dart';

/// What the brand actually reached.
///
/// Every figure is the brand's own dashboard rather than the public page's
/// summary: page opens and code copies are nobody else's business, and the
/// private endpoint answers for a brand still in review, which has no public
/// page to read at all.
///
/// The design's dashboard has an impressions cell and a click-through rate.
/// Neither is here, and the card says why in as many words — the sentence
/// comes from the server, so the reason and the missing number can never drift
/// apart. Printing a figure we cannot measure onto a surface a brand pays for
/// is the one thing this card must not do, so it prints the absence instead.
class BrandReachBlock extends StatelessWidget {
  const BrandReachBlock({super.key, required this._dashboard});

  final BrandDashboard _dashboard;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.reach;

    final figures = <(String, String, Key?)>[
      ('${_dashboard.playersReached}', t.playersReached, null),
      ('${_dashboard.tournamentsFunded}', t.tournaments, null),
      ('${_dashboard.tournamentJoins}', t.joins, null),
      ('${_dashboard.pageOpens}', t.pageOpens, E2eKeys.brandReachPageOpens),
      ('${_dashboard.perkCopies}', t.perkCopies, E2eKeys.brandReachPerkCopies),
      (formatSponsorMoney(_dashboard.spent), t.spent, null),
      // Null, not zero, until there is something to divide: a cost per player
      // of 0 reads as "free" where a dash reads as "not yet".
      (
        _dashboard.costPerPlayer == null
            ? t.noFigureYet
            : formatSponsorMoney(_dashboard.costPerPlayer!),
        t.costPerPlayer,
        null,
      ),
    ];

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.h2),
          const SizedBox(height: 14),
          Wrap(
            spacing: 26,
            runSpacing: 16,
            children: figures
                .map(
                  (figure) => ReachFigure(
                    value: figure.$1,
                    label: figure.$2,
                    valueKey: figure.$3,
                  ),
                )
                .toList(),
          ),
          if (_dashboard.dailyOpens.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(t.opensWeek.toUpperCase(), style: AppText.label),
            const SizedBox(height: 8),
            OpensWeekChart(opens: _dashboard.dailyOpens),
          ],
          const SizedBox(height: 14),
          Text(
            _dashboard.reasonNoRate.isEmpty
                ? t.noImpressions
                : _dashboard.reasonNoRate,
            style: AppText.captionFaint,
          ),
        ],
      ),
    );
  }
}
