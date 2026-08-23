import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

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

    final figures = <(String, String)>[
      ('${_dashboard.playersReached}', t.playersReached),
      ('${_dashboard.tournamentsFunded}', t.tournaments),
      ('${_dashboard.tournamentJoins}', t.joins),
      ('${_dashboard.pageOpens}', t.pageOpens),
      ('${_dashboard.perkCopies}', t.perkCopies),
      (formatSponsorMoney(_dashboard.spent), t.spent),
      // Null, not zero, until there is something to divide: a cost per player
      // of 0 reads as "free" where a dash reads as "not yet".
      (
        _dashboard.costPerPlayer == null
            ? t.noFigureYet
            : formatSponsorMoney(_dashboard.costPerPlayer!),
        t.costPerPlayer,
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
                .map((figure) => _Figure(value: figure.$1, label: figure.$2))
                .toList(),
          ),
          if (_dashboard.dailyOpens.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(t.opensWeek.toUpperCase(), style: AppText.label),
            const SizedBox(height: 8),
            _OpensWeek(opens: _dashboard.dailyOpens),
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

class _Figure extends StatelessWidget {
  const _Figure({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 128,
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: Text(
              value,
              style: AppText.h2.copyWith(color: Palette.yellow),
            ),
          ),
          const SizedBox(height: 4),
          Text(label.toUpperCase(), style: AppText.label),
        ],
      ),
    );
  }
}

/// Seven days of page opens, oldest first.
///
/// Bars rather than a line, and every day drawn even when it is empty: a chart
/// that skips a quiet day tells a lie about which day was which. The zeroes
/// are filled server-side for the same reason.
class _OpensWeek extends StatelessWidget {
  const _OpensWeek({required this.opens});

  final List<int> opens;

  @override
  Widget build(BuildContext context) {
    final peak = opens.fold(0, (highest, day) => day > highest ? day : highest);

    return SizedBox(
      height: 46,
      child: Row(
        crossAxisAlignment: .end,
        children: opens
            .map(
              (day) => Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 3),
                  child: Container(
                    // A day with nothing in it still gets a sliver, so the
                    // seven days read as seven days rather than as four.
                    height: peak == 0 ? 2 : 2 + 42 * (day / peak),
                    decoration: BoxDecoration(
                      color: day == 0
                          ? Palette.line
                          : Palette.yellow.withValues(alpha: 0.75),
                      borderRadius: AppRadii.brSm,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}
