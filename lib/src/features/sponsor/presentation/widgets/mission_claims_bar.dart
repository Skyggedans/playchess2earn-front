import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// How far a mission has got through its own budget.
///
/// The bar is the *money*, not the head count: how many people could still be
/// paid is what decides whether a brand adds to it. The counts sit beside it
/// because "178 reached, 121 paid" is the sentence a brand actually reads.
class MissionClaimsBar extends StatelessWidget {
  const MissionClaimsBar({super.key, required this._mission});

  final SponsorMission _mission;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.missions;
    final budget = _mission.totalBudget;

    final spent = budget <= 0
        ? 0.0
        : ((_mission.paid + _mission.committed) / budget).clamp(0.0, 1.0);

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        ClipRRect(
          borderRadius: AppRadii.brSm,
          child: SizedBox(
            height: 8,
            // Stretched: a childless `ColoredBox` under a Row's loose
            // constraints collapses to zero height.
            child: Row(
              crossAxisAlignment: .stretch,
              children: [
                // Rounded to a whole percent so a mission that has paid a
                // fraction of a cent does not render a one-pixel sliver.
                Expanded(
                  flex: (spent * 100).round().clamp(0, 100),
                  child: const ColoredBox(color: Palette.green),
                ),
                Expanded(
                  flex: 100 - (spent * 100).round().clamp(0, 100),
                  child: const ColoredBox(color: Palette.navy3),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(
          t.claims(reached: _mission.claimsReached, paid: _mission.claimsPaid),
          style: AppText.captionFaint,
        ),
      ],
    );
  }
}
