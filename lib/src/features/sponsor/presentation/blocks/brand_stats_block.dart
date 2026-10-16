import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// The four headline numbers.
///
/// Every one of them is exact. There is deliberately no impressions cell and no
/// click-through rate: nothing on the platform counts a render, so a rate has
/// no denominator. "Players reached" is what stands in their place, and it is a
/// count of real distinct entrants.
class BrandStatsBlock extends StatelessWidget {
  const BrandStatsBlock({super.key, required this.stats, this.isBig = false});

  final SponsorStats stats;

  /// The showcase layout: larger numbers, one row from tablet width up and two
  /// by two on a phone, instead of the compact tiles.
  final bool isBig;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.stats;
    final width = MediaQuery.sizeOf(context).width;
    final isPhone = isBig
        ? width < Breakpoints.tablet
        : width <= Breakpoints.phone;

    final cells = [
      _Stat(
        value: formatSponsorMoney(stats.addedToPrizePools),
        label: t.addedToPrizePools,
        isMoney: true,
        isBig: isBig,
      ),
      _Stat(
        value: formatSponsorCount(stats.tournamentsSponsored),
        label: t.tournamentsSponsored,
        isBig: isBig,
      ),
      _Stat(
        value: formatSponsorCount(stats.playersReached),
        label: t.playersReached,
        isBig: isBig,
      ),
      _Stat(
        value: formatSponsorMoney(stats.biggestPrizePool),
        label: t.biggestPrizePool,
        isMoney: true,
        isBig: isBig,
      ),
    ];

    // A Wrap of fixed-width cells rather than a GridView: a grid needs an
    // aspect ratio decided up front, and "ADDED TO PRIZE POOLS" wraps to two
    // lines in a phone-width column — which overflows whatever ratio was
    // guessed. Letting each cell take its own height cannot overflow at all.
    return LayoutBuilder(
      builder: (context, constraints) {
        const gap = 14.0;
        final columns = isPhone ? 2 : 4;
        final width = (constraints.maxWidth - gap * (columns - 1)) / columns;

        return Wrap(
          spacing: gap,
          runSpacing: gap,
          children: [
            for (final cell in cells) SizedBox(width: width, child: cell),
          ],
        );
      },
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({
    required this.value,
    required this.label,
    required this.isBig,
    this.isMoney = false,
  });

  final String value;
  final String label;
  final bool isMoney;
  final bool isBig;

  @override
  Widget build(BuildContext context) {
    final valueStyle = isBig
        ? AppText.display.copyWith(fontSize: 42, color: Palette.yellow)
        : AppText.h3.copyWith(color: Palette.yellow);

    return SurfaceCard(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisAlignment: .center,
        mainAxisSize: .min,
        children: [
          // Two columns on a phone leave a cell narrower than a coin plus six
          // digits at display size. Scaling down beats clipping the number.
          FittedBox(
            fit: .scaleDown,
            alignment: .centerLeft,
            child: isMoney
                ? CoinAmount(
                    amount: value,
                    size: isBig ? 26 : 19,
                    style: valueStyle,
                  )
                : Text(value, style: valueStyle),
          ),
          const SizedBox(height: 4),
          Text(label.toUpperCase(), style: AppText.label),
        ],
      ),
    );
  }
}
