import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/social_links.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';
import 'package:url_launcher/link.dart';

/// The landing footer: brand + tagline + socials, four link columns, and the
/// legal/jurisdiction fine print.
///
/// The columns are intentionally part-live: see [FooterDestination].
class FooterBlock extends StatelessWidget {
  const FooterBlock({super.key, required this._onFollow});

  /// Where a live footer entry goes. The page owns this because four of the
  /// destinations are anchors into the page itself.
  final ValueChanged<FooterDestination> _onFollow;

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.footer;

    final brand = _FooterBrand(tagline: t.tagline);

    final columns = _FooterColumns(
      columns: [
        (t.playTitle, t.play, FooterDestination.play),
        (t.learnTitle, t.learn, FooterDestination.learn),
        (t.companyTitle, t.company, FooterDestination.company),
        (t.legalTitle, t.legal, FooterDestination.legal),
      ],
      onFollow: _onFollow,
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
                  for (final ticker in t.pay) _PayBadge(label: ticker),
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
  const _FooterBrand({required this._tagline});

  final String _tagline;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text.rich(
          const TextSpan(
            children: [
              // The mark stands on the wordmark's baseline, as it does in the
              // app-bar logo.
              WidgetSpan(
                alignment: .baseline,
                baseline: .alphabetic,
                child: Padding(
                  padding: EdgeInsets.only(right: 8),
                  child: BrandMark(size: 24),
                ),
              ),
              TextSpan(text: 'PlayIn'),
              TextSpan(
                text: 'Chess',
                style: TextStyle(color: Palette.yellow),
              ),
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
          children: [for (final link in socialLinks) _SocialPill(link: link)],
        ),
      ],
    );
  }
}

/// One of our social channels, opening in a new tab.
class _SocialPill extends StatelessWidget {
  const _SocialPill({required this._link});

  final SocialLink _link;

  @override
  Widget build(BuildContext context) {
    return Link(
      uri: _link.url,
      target: LinkTarget.blank,
      builder: (context, followLink) => MouseRegion(
        cursor: SystemMouseCursors.click,
        child: GestureDetector(
          onTap: followLink,
          behavior: .opaque,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Palette.navy2,
              borderRadius: AppRadii.brSm,
              border: Border.all(color: Palette.line),
            ),
            child: Text(_link.label, style: AppText.captionMedium),
          ),
        ),
      ),
    );
  }
}

class _FooterColumns extends StatelessWidget {
  const _FooterColumns({required this._columns, required this._onFollow});

  /// Each column's title, its translated labels and, position for position,
  /// where each label leads.
  final List<(String, List<String>, List<FooterDestination?>)> _columns;

  final ValueChanged<FooterDestination> _onFollow;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 32,
      runSpacing: 28,
      children: [
        for (final (title, links, destinations) in _columns)
          SizedBox(
            width: 150,
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(title.toUpperCase(), style: AppText.label),
                const SizedBox(height: 14),
                for (final (i, link) in links.indexed)
                  _FooterLink(
                    label: link,
                    onTap: switch (destinations.elementAtOrNull(i)) {
                      final destination? => () => _onFollow(destination),
                      null => null,
                    },
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Where a footer entry leads.
///
/// The mockup renders all of them as anchors, but every one of its hrefs is `#`
/// with `preventDefault` — they are placeholders there too. So rather than
/// imitate a link, only the entries with a real destination are live: routes,
/// four anchors into this page and the contact page — the same set the lobby's
/// footer leads to. The rest stay plain text, because a pointer cursor over a
/// word that does nothing is worse than no cursor at all.
///
/// An entry is matched by its place in its column, never by its label: the
/// labels are translated, and matching on the English words left the whole
/// footer, the legal pages included, dead in every other language.
enum FooterDestination {
  lobby,
  createGame,
  tournaments,
  watchLive,
  howItWorks,
  fairPlay,
  variantsGuide,
  puzzles,
  faq,
  aboutAndMission,
  careers,
  blog,
  contact,
  termsOfService,
  privacyPolicy,
  responsiblePlay,
  amlKyc,
  licensing;

  /// `landing.footer.play`, entry for entry. Over-the-board has no page.
  static const List<FooterDestination?> play = [
    lobby,
    createGame,
    tournaments,
    null,
    watchLive,
  ];

  /// `landing.footer.learn`, entry for entry.
  static const List<FooterDestination?> learn = [
    howItWorks,
    fairPlay,
    variantsGuide,
    puzzles,
    faq,
  ];

  /// `landing.footer.company`, entry for entry.
  static const List<FooterDestination?> company = [
    aboutAndMission,
    careers,
    blog,
    contact,
  ];

  /// `landing.footer.legal`, entry for entry.
  static const List<FooterDestination?> legal = [
    termsOfService,
    privacyPolicy,
    responsiblePlay,
    amlKyc,
    licensing,
  ];
}

class _FooterLink extends StatelessWidget {
  const _FooterLink({required this._label, required this._onTap});

  final String _label;
  final VoidCallback? _onTap;

  @override
  Widget build(BuildContext context) {
    final onTap = _onTap;

    final text = Text(
      _label,
      style: AppText.bodyDim.copyWith(
        fontSize: 13,
        color: onTap == null ? null : Palette.ink,
      ),
    );

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: onTap == null
          ? text
          : MouseRegion(
              cursor: SystemMouseCursors.click,
              child: GestureDetector(
                onTap: onTap,
                behavior: .opaque,
                child: text,
              ),
            ),
    );
  }
}

/// The gold currency chips beside the copyright, as the mockup pairs them.
class _PayBadge extends StatelessWidget {
  const _PayBadge({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Palette.yellowFill12,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Text(
        _label,
        style: AppText.label.copyWith(fontSize: 11, color: Palette.yellow),
      ),
    );
  }
}
