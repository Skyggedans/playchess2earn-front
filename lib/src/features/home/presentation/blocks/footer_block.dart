import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// A footer entry. [location] is null for the ones that have nowhere to go yet,
/// which keeps the record a pure data shape rather than a bag of closures.
typedef _FooterLink = ({String label, String? location});

typedef _FooterCol = ({String title, List<_FooterLink> links});

/// `.site-footer` — brand blurb + link columns + bottom bar.
class FooterBlock extends StatelessWidget {
  const FooterBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    final cols = <_FooterCol>[
      (
        title: l10n.home.footer.colPlay,
        links: [
          (label: l10n.home.footer.lobby, location: null),
          (label: l10n.home.footer.createGame, location: null),
          (label: l10n.home.footer.tournaments, location: '/tournaments'),
          (label: l10n.home.footer.overTheBoard, location: null),
          (label: l10n.home.footer.watchLive, location: null),
        ],
      ),
      (
        title: l10n.home.footer.colLearn,
        links: [
          (label: l10n.home.footer.howItWorks, location: null),
          (label: l10n.home.footer.fairPlay, location: null),
          (label: l10n.home.footer.variantsGuide, location: null),
          (label: l10n.home.footer.puzzles, location: '/puzzles'),
          (label: l10n.home.footer.faq, location: null),
        ],
      ),
      (
        title: l10n.home.footer.colCompany,
        links: [
          (label: l10n.home.footer.aboutMission, location: null),
          (label: l10n.home.footer.careers, location: null),
          (label: l10n.home.footer.blog, location: null),
          (label: l10n.home.footer.pressKit, location: null),
          (label: l10n.home.footer.contact, location: null),
        ],
      ),
      (
        title: l10n.home.footer.colLegal,
        links: [
          (label: l10n.home.footer.terms, location: null),
          (label: l10n.home.footer.privacy, location: null),
          // The one legal link that now leads somewhere: the limits,
          // timeouts and self-exclusion the footer has been promising.
          (
            label: l10n.home.footer.responsiblePlay,
            location: '/settings/responsible-play',
          ),
          (label: l10n.home.footer.amlKyc, location: null),
          (label: l10n.home.footer.licensing, location: null),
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
              _Top(cols: cols),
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
  const _Top({required this._cols});

  final List<_FooterCol> _cols;

  @override
  Widget build(BuildContext context) {
    final columns = _Columns(cols: _cols);

    return AdaptiveArea(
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
  const _Columns({required this._cols});

  final List<_FooterCol> _cols;

  @override
  Widget build(BuildContext context) {
    // Four link columns all the way down to a tiny phone, where they pair up —
    // as in the mockup, which never shows three.
    return SteppedColumns(
      columns: 4,
      narrower: {Breakpoints.tinyPhone: 2},
      spacing: 24,
      runSpacing: 24,
      children: [
        for (final col in _cols)
          _LinkColumn(title: col.title, links: col.links),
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
        const Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            _SocialChip(label: 'X'),
            _SocialChip(label: 'Discord'),
            _SocialChip(label: 'Telegram'),
            _SocialChip(label: 'Twitch'),
          ],
        ),
      ],
    );
  }
}

class _SocialChip extends StatelessWidget {
  const _SocialChip({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Text(
        _label,
        style: const TextStyle(
          fontSize: 12.5,
          fontWeight: FontWeight.w700,
          color: Palette.inkDim,
        ),
      ),
    );
  }
}

class _LinkColumn extends StatelessWidget {
  const _LinkColumn({required this._title, required this._links});

  final String _title;
  final List<_FooterLink> _links;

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
        for (final link in _links) _FooterLinkText(link: link),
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

    return AdaptiveArea(
      at: Breakpoints.smallPhone,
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
  const _FooterLinkText({required this._link});

  final _FooterLink _link;

  @override
  Widget build(BuildContext context) {
    final location = _link.location;

    final label = Text(
      _link.label,
      style: TextStyle(
        fontSize: 13.5,
        color: location == null ? Palette.inkDim : Palette.ink,
      ),
    );

    if (location == null) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 5),
        child: label,
      );
    }

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => GoRouter.of(context).go(location),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 5),
          child: label,
        ),
      ),
    );
  }
}
