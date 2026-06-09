import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/atoms/home_atoms.dart';

/// `.why` — the "Why play for money here?" value strip (4 items).
class WhyPlaySection extends StatelessWidget {
  const WhyPlaySection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    final items = <({String icon, String title, String desc})>[
      (
        icon: 'trophy',
        title: l10n.home.why.skillTitle,
        desc: l10n.home.why.skillDesc,
      ),
      (
        icon: 'shield',
        title: l10n.home.why.fairTitle,
        desc: l10n.home.why.fairDesc,
      ),
      (
        icon: 'plus',
        title: l10n.home.why.payoutsTitle,
        desc: l10n.home.why.payoutsDesc,
      ),
      (
        icon: 'bolt',
        title: l10n.home.why.watchTitle,
        desc: l10n.home.why.watchDesc,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(l10n.home.why.heading, style: AppText.h3),
          const SizedBox(height: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 640),
            child: Text(
              l10n.home.why.subtitle,
              style: const TextStyle(
                fontSize: 14,
                height: 1.5,
                color: Palette.inkDim,
              ),
            ),
          ),
          const SizedBox(height: 16),
          AdaptiveColumns(
            minItemWidth: 220,
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final item in items)
                _WhyItem(
                  icon: homeIcon(item.icon),
                  title: item.title,
                  desc: item.desc,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _WhyItem extends StatelessWidget {
  const _WhyItem({required this.icon, required this.title, required this.desc});

  final IconData icon;
  final String title;
  final String desc;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      radius: AppRadii.brLg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          GlyphBadge(icon: icon),
          const SizedBox(height: 11),
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            desc,
            style: const TextStyle(
              fontSize: 12.5,
              height: 1.5,
              color: Palette.inkDim,
            ),
          ),
        ],
      ),
    );
  }
}
