import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/social_links.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';
import 'package:url_launcher/link.dart';

/// Where a live footer entry goes.
///
/// An enum rather than the label, because the labels are translated and a
/// switch over them would quietly go dead in the second locale.
enum HomeFooterDestination {
  lobby,
  createGame,
  tournaments,
  watchLive,
  puzzles,
  fairPlay,
  variantsGuide,
  aboutMission,
  careers,
  blog,
  contact,
  responsiblePlay,
  amlKyc,
  jurisdictions,
  terms,
  privacy,
}

/// A footer entry. [destination] is null for the ones that have nowhere to go,
/// which keeps the record a pure data shape rather than a bag of closures.
typedef _FooterLink = ({String label, HomeFooterDestination? destination});

typedef _FooterCol = ({String title, List<_FooterLink> links});

/// `.site-footer` — brand blurb + link columns + bottom bar.
///
/// The columns are deliberately part-live, the same call the landing footer
/// made: the mockup renders all twenty as anchors, but every one of its hrefs
/// is `#` with `preventDefault`, so imitating a link would be inventing a
/// destination. Sixteen of them lead somewhere real; the other four stay
/// plain text, because a pointer cursor over a word that does nothing is worse
/// than no cursor at all.
///
/// Deliberately dead, and why: Over-the-board, How it works and FAQ have no
/// page in this app (the landing's versions are anchors inside the landing,
/// which no route can land on); Press kit has no site. When any of them gets
/// one, it gets a [HomeFooterDestination] and this comment gets shorter.
/// `.foot-bottom` goes to a column at 680; see [_Bottom].
///
/// Over [uiZoom], like every rung: 680 is the mockup's own real pixels and
/// what it is compared against is a logical width. Dividing is what makes
/// it fire at a real 680 — writing the bare 680 fired at a real 816.
const _stackBelow = 680 / uiZoom;

class FooterBlock extends StatelessWidget {
  const FooterBlock({super.key, this._onFollow});

  /// Where a live entry goes. The page owns it because three destinations are
  /// anchors into the page itself. Null leaves every entry inert, which is what
  /// a footer rendered outside the page should do.
  final ValueChanged<HomeFooterDestination>? _onFollow;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    final cols = <_FooterCol>[
      (
        title: l10n.home.footer.colPlay,
        links: [
          (label: l10n.home.footer.lobby, destination: .lobby),
          (label: l10n.home.footer.createGame, destination: .createGame),
          (label: l10n.home.footer.tournaments, destination: .tournaments),
          (label: l10n.home.footer.overTheBoard, destination: null),
          (label: l10n.home.footer.watchLive, destination: .watchLive),
        ],
      ),
      (
        title: l10n.home.footer.colLearn,
        links: [
          (label: l10n.home.footer.howItWorks, destination: null),
          (label: l10n.home.footer.fairPlay, destination: .fairPlay),
          (label: l10n.home.footer.variantsGuide, destination: .variantsGuide),
          (label: l10n.home.footer.puzzles, destination: .puzzles),
          (label: l10n.home.footer.faq, destination: null),
        ],
      ),
      (
        title: l10n.home.footer.colCompany,
        links: [
          (label: l10n.home.footer.aboutMission, destination: .aboutMission),
          (label: l10n.home.footer.careers, destination: .careers),
          (label: l10n.home.footer.blog, destination: .blog),
          (label: l10n.home.footer.pressKit, destination: null),
          (label: l10n.home.footer.contact, destination: .contact),
        ],
      ),
      (
        title: l10n.home.footer.colLegal,
        links: [
          (label: l10n.home.footer.terms, destination: .terms),
          (label: l10n.home.footer.privacy, destination: .privacy),
          // The limits, timeouts and self-exclusion the footer has been
          // promising all along.
          (
            label: l10n.home.footer.responsiblePlay,
            destination: .responsiblePlay,
          ),
          (label: l10n.home.footer.amlKyc, destination: .amlKyc),
          (label: l10n.home.footer.licensing, destination: .jurisdictions),
        ],
      ),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(26, 48, 26, 26),
      decoration: const BoxDecoration(
        color: Palette.navy2,
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: AppLayout.contentMaxWidth,
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              _Top(cols: cols, onFollow: _onFollow),
              const SizedBox(height: 22),
              const Divider(height: 1, color: Palette.line),
              const SizedBox(height: 22),
              const _Bottom(),
            ],
          ),
        ),
      ),
    );
  }
}

class _Top extends StatelessWidget {
  const _Top({required this._cols, required this._onFollow});

  final List<_FooterCol> _cols;
  final ValueChanged<HomeFooterDestination>? _onFollow;

  @override
  Widget build(BuildContext context) {
    final columns = _Columns(cols: _cols, onFollow: _onFollow);

    return AdaptiveWindow(
      at: Breakpoints.laptop,
      narrow: (_) => Column(
        crossAxisAlignment: .start,
        children: [const _Brand(), const SizedBox(height: 28), columns],
      ),
      wide: (_) => Row(
        crossAxisAlignment: .start,
        children: [
          const Expanded(flex: 13, child: _Brand()),
          const SizedBox(width: 40),
          Expanded(flex: 20, child: columns),
        ],
      ),
    );
  }
}

class _Columns extends StatelessWidget {
  const _Columns({required this._cols, required this._onFollow});

  final List<_FooterCol> _cols;
  final ValueChanged<HomeFooterDestination>? _onFollow;

  @override
  Widget build(BuildContext context) {
    // Four link columns all the way down to a tiny phone, where they pair up —
    // as in the mockup, which never shows three.
    return SteppedColumns(
      columns: 4,
      narrower: {Breakpoints.tinyPhone: 2},
      measure: .window,
      spacing: 24,
      runSpacing: 24,
      // `.foot-cols` is a grid (`design/homepage.css:624`): the four columns
      // run to one depth however many links each of them carries.
      isStretched: true,
      children: [
        for (final col in _cols)
          _LinkColumn(title: col.title, links: col.links, onFollow: _onFollow),
      ],
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        const Text.rich(
          TextSpan(
            children: [
              // The mark stands on the wordmark's baseline, as it does in the
              // app-bar logo.
              WidgetSpan(
                alignment: .baseline,
                baseline: .alphabetic,
                child: Padding(
                  padding: EdgeInsetsDirectional.only(end: 8),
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
          style: TextStyle(
            fontFamily: displayFontFamily,
            fontSize: 24,
            color: Palette.ink,
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 320),
          child: Text(
            context.t.home.footer.tagline,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.6,
              color: Palette.inkDim,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [for (final link in socialLinks) _SocialChip(link: link)],
        ),
      ],
    );
  }
}

/// One of our social channels, opening in a new tab.
class _SocialChip extends StatelessWidget {
  const _SocialChip({required this._link});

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
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              color: Palette.navy3,
              borderRadius: AppRadii.brSm,
              border: Border.all(color: Palette.line),
            ),
            child: Text(
              _link.label,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w700,
                color: Palette.inkDim,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _LinkColumn extends StatelessWidget {
  const _LinkColumn({
    required this._title,
    required this._links,
    required this._onFollow,
  });

  final String _title;
  final List<_FooterLink> _links;
  final ValueChanged<HomeFooterDestination>? _onFollow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        Text(
          _title.toUpperCase(),
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w800,
            letterSpacing: .5,
            color: Palette.inkFaint,
          ),
        ),
        const SizedBox(height: 12),
        for (final link in _links)
          _FooterLinkText(link: link, onFollow: _onFollow),
      ],
    );
  }
}

class _Bottom extends StatelessWidget {
  const _Bottom();

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    final copyright = Text(
      l10n.home.footer.copyright,
      style: const TextStyle(fontSize: 12.5, color: Palette.inkFaint),
    );

    final pay = Row(
      mainAxisSize: .min,
      children: [
        const _PayBadge('USDT'),
        const SizedBox(width: 10),
        const _PayBadge('USDC'),
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            l10n.home.footer.responsibly,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 12.5, color: Palette.inkFaint),
          ),
        ),
      ],
    );

    // `.foot-bottom` stacks at ≤680 (`design/homepage.css:711`). Stated exactly
    // rather than snapped to `Breakpoints.phone`: the 720 rung is a typography
    // tolerance, and here it would stack the row 40px early. `smallPhone` was
    // worse still — 560 against the footer's own gutter switched at a window of
    // ~592.
    return AdaptiveWindow(
      at: _stackBelow,
      narrow: (_) => Column(
        crossAxisAlignment: .start,
        children: [copyright, const SizedBox(height: 10), pay],
      ),
      wide: (_) => Row(
        children: [
          Expanded(child: copyright),
          const SizedBox(width: 16),
          pay,
        ],
      ),
    );
  }
}

class _PayBadge extends StatelessWidget {
  const _PayBadge(this._label);

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: const BorderRadius.all(Radius.circular(6)),
        border: Border.all(color: Palette.line),
      ),
      child: Text(
        _label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w800,
          color: Palette.inkDim,
        ),
      ),
    );
  }
}

/// One footer entry. Only the ones with a destination are interactive — the
/// rest are still copy, so they must not offer a pointer or a tap target.
class _FooterLinkText extends StatelessWidget {
  const _FooterLinkText({required this._link, required this._onFollow});

  final _FooterLink _link;
  final ValueChanged<HomeFooterDestination>? _onFollow;

  @override
  Widget build(BuildContext context) {
    final destination = _link.destination;
    final onFollow = _onFollow;
    final isLive = destination != null && onFollow != null;

    final label = Text(
      _link.label,
      style: AppText.bodyDim.copyWith(
        fontSize: 13.5,
        color: isLive ? Palette.ink : null,
      ),
    );

    if (!isLive) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: label,
      );
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => onFollow(destination),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: label,
        ),
      ),
    );
  }
}
