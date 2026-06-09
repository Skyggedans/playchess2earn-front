import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/home/presentation/redesign/atoms/home_atoms.dart';

typedef _Point = ({String icon, String title, String desc, bool hi});

/// `.mission` — full-width mission band with eyebrow, headline, lede and three
/// points. Points are 3-up on wide screens and stack on narrow ones (≤980px).
class MissionSection extends StatelessWidget {
  const MissionSection({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;
    final stacked = MediaQuery.sizeOf(context).width <= 980;

    final points = <_Point>[
      (
        icon: 'trophy',
        title: l10n.home.mission.stakesTitle,
        desc: l10n.home.mission.stakesDesc,
        hi: false,
      ),
      (
        icon: 'board',
        title: l10n.home.mission.otbTitle,
        desc: l10n.home.mission.otbDesc,
        hi: true,
      ),
      (
        icon: 'shield',
        title: l10n.home.mission.fairTitle,
        desc: l10n.home.mission.fairDesc,
        hi: false,
      ),
    ];

    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: EdgeInsets.symmetric(
        horizontal: stacked ? 22 : 26,
        vertical: stacked ? 52 : 64,
      ),
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -1.1),
          radius: 1.1,
          colors: [Palette.yellowFill12, Palette.navy1],
          stops: [0, .7],
        ),
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 940),
          child: Column(
            children: [
              _Eyebrow(label: l10n.home.mission.eyebrow),
              const SizedBox(height: 16),
              Text(
                l10n.home.mission.headline,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontFamily: kDisplayFontFamily,
                  fontSize: 40,
                  height: 1.1,
                  color: Palette.ink,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.home.mission.lede,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  height: 1.7,
                  color: Palette.inkDim,
                ),
              ),
              const SizedBox(height: 34),
              _Points(stacked: stacked, points: points),
            ],
          ),
        ),
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Container(
          width: 7,
          height: 7,
          decoration: const BoxDecoration(
            color: Palette.yellow,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: Palette.yellowFill20,
                blurRadius: 0,
                spreadRadius: 4,
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
            color: Palette.yellow,
          ),
        ),
      ],
    );
  }
}

class _Points extends StatelessWidget {
  const _Points({required this.stacked, required this.points});

  final bool stacked;
  final List<_Point> points;

  @override
  Widget build(BuildContext context) {
    final items = [
      for (final p in points)
        _PointCard(
          icon: homeIcon(p.icon),
          title: p.title,
          desc: p.desc,
          highlight: p.hi,
        ),
    ];

    if (stacked) {
      return Column(
        children: [
          for (var i = 0; i < items.length; i++) ...[
            if (i > 0) const SizedBox(height: 14),
            items[i],
          ],
        ],
      );
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        for (var i = 0; i < items.length; i++) ...[
          if (i > 0) const SizedBox(width: 14),
          Expanded(child: items[i]),
        ],
      ],
    );
  }
}

class _PointCard extends StatelessWidget {
  const _PointCard({
    required this.icon,
    required this.title,
    required this.desc,
    required this.highlight,
  });

  final IconData icon;
  final String title;
  final String desc;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        gradient: highlight
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Palette.yellowFill08, Palette.navy2],
              )
            : null,
        borderRadius: AppRadii.brXl,
        border: Border.all(
          color: highlight ? Palette.lineStrong : Palette.line,
        ),
        boxShadow: highlight ? kPrimaryShadow : null,
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          GlyphBadge(
            icon: icon,
            boxSize: 42,
            iconSize: 20,
            background: Palette.yellowFill16,
            radius: const BorderRadius.all(Radius.circular(11)),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Palette.ink,
                  ),
                ),
                const SizedBox(height: 4),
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
          ),
        ],
      ),
    );
  }
}
