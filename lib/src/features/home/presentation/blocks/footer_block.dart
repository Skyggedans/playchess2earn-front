import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

typedef _FooterCol = ({String title, List<String> links});

/// `.site-footer` — brand blurb + link columns + bottom bar.
class FooterBlock extends StatelessWidget {
  const FooterBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;
    final stacked = MediaQuery.sizeOf(context).width <= 980;

    final cols = <_FooterCol>[
      (
        title: l10n.home.footer.colPlay,
        links: [
          l10n.home.footer.lobby,
          l10n.home.footer.createGame,
          l10n.home.footer.tournaments,
          l10n.home.footer.overTheBoard,
          l10n.home.footer.watchLive,
        ],
      ),
      (
        title: l10n.home.footer.colLearn,
        links: [
          l10n.home.footer.howItWorks,
          l10n.home.footer.fairPlay,
          l10n.home.footer.variantsGuide,
          l10n.home.footer.puzzles,
          l10n.home.footer.faq,
        ],
      ),
      (
        title: l10n.home.footer.colCompany,
        links: [
          l10n.home.footer.aboutMission,
          l10n.home.footer.careers,
          l10n.home.footer.blog,
          l10n.home.footer.pressKit,
          l10n.home.footer.contact,
        ],
      ),
      (
        title: l10n.home.footer.colLegal,
        links: [
          l10n.home.footer.terms,
          l10n.home.footer.privacy,
          l10n.home.footer.responsiblePlay,
          l10n.home.footer.amlKyc,
          l10n.home.footer.licensing,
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
              _Top(stacked: stacked, cols: cols),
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
  const _Top({required this._stacked, required this._cols});

  final bool _stacked;
  final List<_FooterCol> _cols;

  @override
  Widget build(BuildContext context) {
    final columns = _Columns(cols: _cols);

    if (_stacked) {
      return Column(
        crossAxisAlignment: .start,
        children: [const _Brand(), const SizedBox(height: 28), columns],
      );
    }

    return Row(
      crossAxisAlignment: .start,
      children: [
        const Expanded(flex: 13, child: _Brand()),
        const SizedBox(width: 40),
        Expanded(flex: 20, child: columns),
      ],
    );
  }
}

class _Columns extends StatelessWidget {
  const _Columns({required this._cols});

  final List<_FooterCol> _cols;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 24,
      runSpacing: 24,
      children: [
        for (final col in _cols)
          SizedBox(
            width: 150,
            child: _LinkColumn(title: col.title, links: col.links),
          ),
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
              TextSpan(
                text: '♟ ',
                style: TextStyle(color: Palette.yellow),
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
  final List<String> _links;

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
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Text(
              link,
              style: const TextStyle(fontSize: 13.5, color: Palette.inkDim),
            ),
          ),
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

    return LayoutBuilder(
      builder: (context, c) {
        if (c.maxWidth < 520) {
          return Column(
            crossAxisAlignment: .start,
            children: [copyright, const SizedBox(height: 10), pay],
          );
        }

        return Row(
          children: [
            Expanded(child: copyright),
            const SizedBox(width: 16),
            pay,
          ],
        );
      },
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
