import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';

/// The brand band: variant A's hero.
///
/// The design paints the accent across the left 63% and lets the page surface
/// take the rest — a hard gradient stop rather than a fade, so the wordmark
/// sits on flat colour and stays legible. Below the tablet breakpoint the split
/// stops making sense (the right third has nothing in it) and the band goes
/// solid, with the call to action moving underneath.
class BrandHeroBlock extends StatelessWidget {
  const BrandHeroBlock({
    super.key,
    required this.page,
    required this.onBecomeSponsor,
  });

  final SponsorProfile page;
  final VoidCallback onBecomeSponsor;

  static const double _accentStop = 0.63;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.page;
    final accent = accentOf(page.accent);
    final ink = onAccent(accent);
    final isWide = MediaQuery.sizeOf(context).width > Breakpoints.desktop;

    final info = _HeroInfo(page: page, accent: accent);

    final action = _HeroAction(
      label: t.becomeSponsor,
      note: t.fromPerEvent(amount: '500'),
      onPressed: onBecomeSponsor,
    );

    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: const Alignment(-1, -0.35),
          end: const Alignment(1, 0.35),
          colors: [accent, accent, Palette.navy2],
          stops: isWide ? const [0, _accentStop, _accentStop] : const [0, 1, 1],
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 26),
        child: isWide
            ? Row(
                crossAxisAlignment: .center,
                children: [
                  BrandLogo(
                    name: page.name,
                    logoUrl: page.logoUrl,
                    accent: page.accent,
                  ),
                  const SizedBox(width: 26),
                  Expanded(child: info),
                  const SizedBox(width: 26),
                  action,
                ],
              )
            : Column(
                crossAxisAlignment: .start,
                children: [
                  Row(
                    crossAxisAlignment: .start,
                    children: [
                      BrandLogo(
                        name: page.name,
                        logoUrl: page.logoUrl,
                        accent: page.accent,
                        size: 64,
                      ),
                      const SizedBox(width: 16),
                      Expanded(child: info),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Align(alignment: .centerLeft, child: action),
                ],
              ),
      ),
    );
  }
}

class _HeroInfo extends StatelessWidget {
  const _HeroInfo({required this.page, required this.accent});

  final SponsorProfile page;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.page;
    final ink = onAccent(accent);
    final dim = onAccentDim(accent);
    final about = page.about;
    final since = page.sponsorSince;

    final meta = [
      if (since != null) t.sponsorSince(date: formatMonthYear(since)),
      if (page.company.website != null) _host(page.company.website!),
    ].join(' · ');

    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Wrap(
          spacing: 13,
          runSpacing: 8,
          crossAxisAlignment: .center,
          children: [
            Text(
              page.name,
              style: AppText.brand.copyWith(
                fontSize: 32,
                letterSpacing: 4,
                color: ink,
              ),
            ),
            if (page.isVerified)
              Tooltip(
                message: t.verifiedTooltip,
                child: Pill(
                  background: ink.withValues(alpha: 0.12),
                  foreground: ink,
                  child: Text('✓ ${t.verified}'),
                ),
              ),
            Text(
              page.categoryLabel.toUpperCase(),
              style: AppText.label.copyWith(color: dim),
            ),
          ],
        ),
        if (about != null && about.isNotEmpty) ...[
          const SizedBox(height: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560),
            child: Text(
              about,
              style: AppText.bodyStrong.copyWith(color: ink, height: 1.6),
            ),
          ),
        ],
        if (meta.isNotEmpty) ...[
          const SizedBox(height: 8),
          Text(meta, style: AppText.captionStrong.copyWith(color: dim)),
        ],
      ],
    );
  }

  /// `nordwing.example.com` — the host, without the scheme people never read.
  String _host(String website) {
    final uri = Uri.tryParse(website);

    if (uri == null || uri.host.isEmpty) return website;

    return uri.host;
  }
}

class _HeroAction extends StatelessWidget {
  const _HeroAction({
    required this.label,
    required this.note,
    required this.onPressed,
  });

  final String label;
  final String note;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .end,
      mainAxisSize: .min,
      children: [
        GoldButton(onPressed: onPressed, child: Text(label)),
        const SizedBox(height: 8),
        Text(note, style: AppText.captionFaint),
      ],
    );
  }
}
