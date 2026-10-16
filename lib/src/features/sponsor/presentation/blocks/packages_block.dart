import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// The three partnership tiers.
///
/// Only a tier the server marks self-serve gets a working "Start now". The
/// other two promise placements that are not built yet, and a button that sold
/// them would be selling something that does not exist — so they say "Talk to
/// us" and mean it. The flag comes from the server precisely so the page and
/// the product cannot disagree the day one of those ships.
class PackagesBlock extends StatelessWidget {
  const PackagesBlock({
    super.key,
    required this.packages,
    required this.onStart,
    required this.onTalk,
  });

  final List<SponsorPackage> packages;
  final void Function(SponsorPackage tier) onStart;
  final VoidCallback onTalk;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.packages;
    final isWide = MediaQuery.sizeOf(context).width > Breakpoints.desktop;

    final tiers = [
      for (final tier in packages)
        _Tier(tier: tier, onStart: () => onStart(tier), onTalk: onTalk),
    ];

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        Text(t.title, style: AppText.h3),
        const SizedBox(height: 8),
        Text(t.subtitle, style: AppText.caption),
        const SizedBox(height: 20),
        if (isWide)
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: .stretch,
              children: [
                for (final tier in tiers) ...[
                  Expanded(child: tier),
                  if (tier != tiers.last) const SizedBox(width: 18),
                ],
              ],
            ),
          )
        else
          Column(
            crossAxisAlignment: .stretch,
            children: [
              for (final tier in tiers) ...[
                tier,
                if (tier != tiers.last) const SizedBox(height: 18),
              ],
            ],
          ),
      ],
    );
  }
}

class _Tier extends StatelessWidget {
  const _Tier({
    required this.tier,
    required this.onStart,
    required this.onTalk,
  });

  final SponsorPackage tier;
  final VoidCallback onStart;
  final VoidCallback onTalk;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.packages;
    final price = tier.fromUsd;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      color: tier.isFeatured ? Palette.navy2 : null,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          if (tier.isFeatured) ...[
            Align(
              alignment: .centerLeft,
              child: Pill(child: Text(t.mostPopular)),
            ),
            const SizedBox(height: 10),
          ],
          Text(tier.name, style: AppText.h2),
          const SizedBox(height: 10),
          if (price == null)
            Text(t.custom, style: AppText.h3.copyWith(color: Palette.yellow))
          else
            // Wrapped rather than a Row: on a narrow phone the unit may not
            // fit beside the sum, and it should drop under it, not off the
            // card.
            Wrap(
              crossAxisAlignment: .end,
              spacing: 6,
              children: [
                Text(t.from, style: AppText.caption),
                CoinAmount(
                  amount: formatSponsorMoney(price),
                  size: 16,
                  style: AppText.h3.copyWith(color: Palette.yellow),
                ),
                Text(_per(context, tier.per), style: AppText.caption),
              ],
            ),
          const SizedBox(height: 16),
          for (final feature in tier.features)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Row(
                crossAxisAlignment: .start,
                children: [
                  // An icon rather than the mockup's ✓: Lato has no glyph for
                  // it, so a host without a fallback face — the goldens among
                  // them — draws a box where the tick was.
                  const Padding(
                    padding: EdgeInsets.only(top: 1),
                    child: Icon(Icons.check, size: 14, color: Palette.green),
                  ),
                  const SizedBox(width: 8),
                  Expanded(child: Text(feature, style: AppText.caption)),
                ],
              ),
            ),
          const SizedBox(height: 8),
          if (tier.isSelfServe)
            GoldButton(
              key: E2eKeys.packageStart(tier.id),
              onPressed: onStart,
              expand: true,
              child: Text(t.startNow),
            )
          else ...[
            GhostButton(
              onPressed: onTalk,
              expand: true,
              child: Text(t.talkToUs),
            ),
            const SizedBox(height: 8),
            Text(t.notSelfServeHint, style: AppText.captionFaint),
          ],
        ],
      ),
    );
  }

  String _per(BuildContext context, String? per) {
    final t = context.t.sponsor.packages;

    return switch (per) {
      'event' => t.perEvent,
      'month' => t.perMonth,
      _ => '',
    };
  }
}
