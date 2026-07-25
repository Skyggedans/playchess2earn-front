import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "Three steps from sign-up to payout" — Deposit, get matched, take the pot.
class HowItWorksBlock extends StatelessWidget {
  const HowItWorksBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.howItWorks;

    final steps = <Widget>[
      _StepCard(
        number: '01',
        icon: Icons.add_circle_outline,
        title: t.step1Title,
        body: t.step1Body,
      ),
      _StepCard(
        number: '02',
        icon: Icons.search,
        title: t.step2Title,
        body: t.step2Body,
      ),
      _StepCard(
        number: '03',
        icon: Icons.emoji_events_outlined,
        title: t.step3Title,
        body: t.step3Body,
      ),
    ];

    return LandingSection(
      child: Column(
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [TextSpan(text: t.title)],
            lede: t.lede,
            centered: true,
          ),
          const SizedBox(height: 44),
          AdaptiveColumns(minItemWidth: 280, maxColumns: 3, children: steps),
        ],
      ),
    );
  }
}

class _StepCard extends StatelessWidget {
  const _StepCard({
    required this._number,
    required this._icon,
    required this._title,
    required this._body,
  });

  final String _number;
  final IconData _icon;
  final String _title;
  final String _body;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            crossAxisAlignment: .start,
            children: [
              Text(
                _number,
                style: AppText.display.copyWith(
                  fontSize: 56,
                  color: Palette.yellow,
                  height: 1,
                ),
              ),
              const Spacer(),
              Icon(_icon, size: 28, color: Palette.yellowGlow),
            ],
          ),
          const SizedBox(height: 18),
          Text(_title, style: AppText.h3.copyWith(fontSize: 20)),
          const SizedBox(height: 10),
          Text(_body, style: AppText.bodyDim.copyWith(height: 1.6)),
        ],
      ),
    );
  }
}
