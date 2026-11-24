import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "A casino turned inside out — built on honesty and control." Four advantages,
/// each with a bottom tag.
class AdvantagesBlock extends StatelessWidget {
  const AdvantagesBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.advantages;

    final cards = <Widget>[
      LandingInfoCard(
        icon: Icons.psychology_outlined,
        title: t.skillTitle,
        body: t.skillBody,
        tag: t.skillTag,
      ),
      LandingInfoCard(
        icon: Icons.verified_user_outlined,
        title: t.fairTitle,
        body: t.fairBody,
        tag: t.fairTag,
        tagMuted: true,
      ),
      LandingInfoCard(
        icon: Icons.monetization_on_outlined,
        title: t.payTitle,
        body: t.payBody,
        tag: t.payTag,
      ),
      LandingInfoCard(
        icon: Icons.visibility_outlined,
        title: t.watchTitle,
        body: t.watchBody,
        tag: t.watchTag,
      ),
    ];

    return LandingSection(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [
              TextSpan(text: t.titleLead),
              goldSpan(t.titleAccent),
            ],
          ),
          const SizedBox(height: 40),
          AdaptiveColumns(minItemWidth: 240, maxColumns: 4, children: cards),
          const SizedBox(height: 28),
          _LanguagesStrip(label: t.languagesLabel),
        ],
      ),
    );
  }
}

/// "Play in your language" and the ten languages the site is offered in, each
/// in its own name (EG-816).
class _LanguagesStrip extends StatelessWidget {
  const _LanguagesStrip({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      crossAxisAlignment: .center,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(end: 6),
          child: Row(
            mainAxisSize: .min,
            spacing: 8,
            children: [
              const Icon(
                Icons.translate_rounded,
                size: 18,
                color: Palette.yellow,
              ),
              Flexible(child: Text(_label, style: AppText.bodyStrong)),
            ],
          ),
        ),
        for (final language in AppLanguage.values)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            decoration: BoxDecoration(
              color: Palette.navy2,
              borderRadius: const BorderRadius.all(Radius.circular(999)),
              border: Border.all(color: Palette.line),
            ),
            child: Text(
              language.nativeName,
              textDirection: language.textDirection,
              style: AppText.captionStrong,
            ),
          ),
      ],
    );
  }
}
