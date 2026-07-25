import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "Pay people to get smarter — not to gamble." The mission band with a radial
/// gold glow and three points.
class MissionBlock extends StatelessWidget {
  const MissionBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.mission;

    final points = <Widget>[
      _MissionPoint(icon: Icons.bolt, title: t.learnTitle, body: t.learnBody),
      _MissionPoint(
        icon: Icons.favorite_border,
        title: t.communityTitle,
        body: t.communityBody,
      ),
      _MissionPoint(
        icon: Icons.monetization_on_outlined,
        title: t.mindTitle,
        body: t.mindBody,
      ),
    ];

    return LandingSection(
      maxWidth: 960,
      decoration: const BoxDecoration(
        gradient: RadialGradient(
          center: Alignment(0, -1.1),
          radius: 1.1,
          colors: [Palette.yellowFill12, Palette.navy1],
          stops: [0, .7],
        ),
      ),
      child: Column(
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [
              TextSpan(text: t.titleLead),
              goldSpan(t.titleAccent),
              TextSpan(text: t.titleTrail),
            ],
            lede: t.lede,
            centered: true,
          ),
          const SizedBox(height: 40),
          AdaptiveColumns(minItemWidth: 240, maxColumns: 3, children: points),
        ],
      ),
    );
  }
}

class _MissionPoint extends StatelessWidget {
  const _MissionPoint({
    required this._icon,
    required this._title,
    required this._body,
  });

  final IconData _icon;
  final String _title;
  final String _body;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Container(
          decoration: const BoxDecoration(
            border: Border(
              top: BorderSide(color: Palette.lineStrong, width: 2),
            ),
          ),
          padding: const EdgeInsets.only(top: 20),
          child: GlyphBadge(
            icon: _icon,
            boxSize: 52,
            iconSize: 26,
            background: Palette.yellowFill14,
            radius: const BorderRadius.all(Radius.circular(14)),
          ),
        ),
        const SizedBox(height: 16),
        Text(_title, style: AppText.h3.copyWith(fontSize: 19)),
        const SizedBox(height: 10),
        Text(_body, style: AppText.bodyDim.copyWith(height: 1.6)),
      ],
    );
  }
}
