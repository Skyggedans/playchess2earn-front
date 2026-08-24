import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/mission_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// One mission on a player's card.
///
/// The right-hand slot is where the honesty lives. A mission whose budget ran
/// out says "ended" — **never a dead button**, which is what the design rules
/// out: a player who taps a Claim that cannot work learns nothing except that
/// the platform is broken.
class MissionRow extends StatelessWidget {
  const MissionRow({
    super.key,
    required this._claim,
    required this._onClaim,
    required this._isBusy,
  });

  final MissionClaim _claim;
  final VoidCallback _onClaim;
  final bool _isBusy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.missions;

    final subtitle = missionCardSubtitle(
      context,
      _claim.template,
      threshold: _claim.threshold,
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Pill(child: Text(missionCategoryLabel(context, _claim.category))),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  missionCardTitle(
                    context,
                    _claim.template,
                    threshold: _claim.threshold,
                  ),
                  style: AppText.captionStrong,
                ),
                if (subtitle != null) ...[
                  const SizedBox(height: 2),
                  Text(subtitle, style: AppText.captionFaint),
                ],
                const SizedBox(height: 6),
                _Progress(claim: _claim),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: .end,
            mainAxisSize: .min,
            children: [
              CoinAmount(
                amount: formatSponsorMoney(_claim.rewardAmount),
                size: 12,
              ),
              const SizedBox(height: 6),
              _Action(claim: _claim, onClaim: _onClaim, isBusy: _isBusy),
            ],
          ),
        ],
      ),
    );
  }
}

class _Progress extends StatelessWidget {
  const _Progress({required this.claim});

  final MissionClaim claim;

  @override
  Widget build(BuildContext context) {
    final done = (claim.progress / claim.threshold).clamp(0.0, 1.0);

    return ClipRRect(
      borderRadius: AppRadii.brSm,
      child: SizedBox(
        height: 5,
        // Stretched: a childless `ColoredBox` under a Row's loose constraints
        // collapses to zero height.
        child: Row(
          crossAxisAlignment: .stretch,
          children: [
            Expanded(
              flex: (done * 100).round().clamp(0, 100),
              child: const ColoredBox(color: Palette.yellow),
            ),
            Expanded(
              flex: 100 - (done * 100).round().clamp(0, 100),
              child: const ColoredBox(color: Palette.navy3),
            ),
          ],
        ),
      ),
    );
  }
}

class _Action extends StatelessWidget {
  const _Action({
    required this.claim,
    required this.onClaim,
    required this.isBusy,
  });

  final MissionClaim claim;
  final VoidCallback onClaim;
  final bool isBusy;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.missions;

    // Ended before anything else: a mission whose fund is gone is over, however
    // far this player got, and saying so beats a button that would fail.
    if (claim.isExhausted && claim.state != .claimable) {
      return Text(t.ended, style: AppText.captionFaint);
    }

    return switch (claim.state) {
      .paid => Text(
        t.claimed,
        style: AppText.caption.copyWith(color: Palette.green),
      ),
      .expired => Text(t.ended, style: AppText.captionFaint),
      .claimable => GoldButton(
        onPressed: isBusy ? null : onClaim,
        child: Text(t.claim),
      ),
      .active || .unknown => Text(
        t.progress(done: claim.progress, total: claim.threshold),
        style: AppText.captionFaint,
      ),
    };
  }
}
