import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The landing footer: brand + tagline + socials, four link columns, and the
/// legal/jurisdiction fine print.
class FooterBlock extends StatelessWidget {
  const FooterBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.footer;

    final brand = _FooterBrand(tagline: t.tagline, socials: t.socials);

    final columns = _FooterColumns(
      columns: [
        (t.playTitle, t.play),
        (t.learnTitle, t.learn),
        (t.companyTitle, t.company),
        (t.legalTitle, t.legal),
      ],
    );

    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: Palette.navy0,
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 56),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: landingFooterMaxWidth),
          child: Column(
            crossAxisAlignment: .start,
            children: [
              // Brand beside the link columns down to a small phone — the
              // footer is the one band that stays wide, so stacking it early
              // just adds scroll.
              AdaptiveArea(
                at: Breakpoints.smallPhone,
                narrow: (_) => Column(
                  crossAxisAlignment: .start,
                  children: [brand, const SizedBox(height: 40), columns],
                ),
                wide: (_) => Row(
                  crossAxisAlignment: .start,
                  children: [
                    Expanded(flex: 3, child: brand),
                    const SizedBox(width: 40),
                    Expanded(flex: 5, child: columns),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              const Divider(height: 1, color: Palette.line),
              const SizedBox(height: 20),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                crossAxisAlignment: .center,
                children: [
                  Text(t.copyright, style: AppText.captionFaint),
                  Text(t.age, style: AppText.captionFaint),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                t.jurisdiction,
                style: AppText.captionFaint.copyWith(height: 1.6),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

const double landingFooterMaxWidth = 1180;

class _FooterBrand extends StatelessWidget {
  const _FooterBrand({required this._tagline, required this._socials});

  final String _tagline;
  final List<String> _socials;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text.rich(
          const TextSpan(
            children: [
              // The pawn stands on the wordmark's baseline, as it does in the
              // app-bar logo.
              WidgetSpan(
                alignment: .baseline,
                baseline: .alphabetic,
                child: Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: PieceMark(role: .pawn, size: 24),
                ),
              ),
              TextSpan(text: 'PlayChess'),
              TextSpan(
                text: '2',
                style: TextStyle(color: Palette.yellow),
              ),
              TextSpan(text: 'Earn'),
            ],
          ),
          style: AppText.brand.copyWith(fontSize: 24),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            _tagline,
            style: AppText.bodyDim.copyWith(fontSize: 13, height: 1.6),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final s in _socials) _SocialPill(label: s)],
        ),
      ],
    );
  }
}

class _SocialPill extends StatelessWidget {
  const _SocialPill({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Text(_label, style: AppText.captionMedium),
    );
  }
}

class _FooterColumns extends StatelessWidget {
  const _FooterColumns({required this._columns});

  final List<(String, List<String>)> _columns;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 32,
      runSpacing: 28,
      children: [
        for (final (title, links) in _columns)
          SizedBox(
            width: 150,
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(title.toUpperCase(), style: AppText.label),
                const SizedBox(height: 14),
                for (final link in links)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text(
                      link,
                      style: AppText.bodyDim.copyWith(fontSize: 13),
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}
