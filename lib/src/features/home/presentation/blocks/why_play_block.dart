import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// `.why` — the "Why play for money here?" value strip (4 items).
class WhyPlayBlock extends StatelessWidget {
  const WhyPlayBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    final items = <({IconData icon, String title, String desc})>[
      (
        icon: Icons.emoji_events_outlined,
        title: l10n.home.why.skillTitle,
        desc: l10n.home.why.skillDesc,
      ),
      (
        icon: Icons.shield_outlined,
        title: l10n.home.why.fairTitle,
        desc: l10n.home.why.fairDesc,
      ),
      (
        icon: Icons.add_rounded,
        title: l10n.home.why.payoutsTitle,
        desc: l10n.home.why.payoutsDesc,
      ),
      (
        icon: Icons.visibility_outlined,
        title: l10n.home.why.watchTitle,
        desc: l10n.home.why.watchDesc,
      ),
    ];

    return Padding(
      padding: const EdgeInsets.only(top: 26),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(
            l10n.home.why.heading,
            style: AppText.h3.sizedAt(
              context,
              at: Breakpoints.phone,
              narrow: 21,
            ),
          ),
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
          SteppedColumns(
            columns: 4,
            narrower: {Breakpoints.phone: 1, Breakpoints.laptop: 2},
            // `.why-grid` is a viewport ladder (`design/homepage.css:650,701`),
            // and this strip sits inside the capped `.hp` column — read against
            // the column it drew one card per row across the whole 681-860 band.
            measure: .window,
            spacing: 14,
            runSpacing: 14,
            children: [
              for (final item in items)
                _WhyItem(icon: item.icon, title: item.title, desc: item.desc),
            ],
          ),
        ],
      ),
    );
  }
}

class _WhyItem extends StatelessWidget {
  const _WhyItem({
    required this._icon,
    required this._title,
    required this._desc,
  });

  final IconData _icon;
  final String _title;
  final String _desc;

  @override
  Widget build(BuildContext context) {
    return SurfaceCard(
      radius: AppRadii.brLg,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          GlyphBadge(icon: _icon),
          const SizedBox(height: 11),
          Text(
            _title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w800,
              color: Palette.ink,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _desc,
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
