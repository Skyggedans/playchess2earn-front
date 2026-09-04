import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

typedef _Point = ({IconData icon, String title, String desc, bool hi});

/// `.mission h2` — `clamp(28px, 3.6vw, 44px)`, re-declared at `≤680`.
const _missionRamp = FontRamp(min: 28, vw: 3.6, max: 44);
const _missionRampPhone = FontRamp(min: 24, vw: 6.5, max: 34);

/// `.mission` — full-width mission band with eyebrow, headline, lede and three
/// points. Points are 3-up on wide screens and stack at `Breakpoints.laptop`.
class MissionBlock extends StatelessWidget {
  const MissionBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.t;

    final points = <_Point>[
      (
        icon: Icons.emoji_events_outlined,
        title: l10n.home.mission.stakesTitle,
        desc: l10n.home.mission.stakesDesc,
        hi: false,
      ),
      (
        icon: Icons.grid_view_rounded,
        title: l10n.home.mission.otbTitle,
        desc: l10n.home.mission.otbDesc,
        hi: true,
      ),
      (
        icon: Icons.shield_outlined,
        title: l10n.home.mission.fairTitle,
        desc: l10n.home.mission.fairDesc,
        hi: false,
      ),
    ];

    // The band is full-bleed, so its own area is the width to read — and it
    // stays right if the band is ever nested in something narrower.
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.laptop);

        return _Band(isStacked: isStacked, points: points, l10n: l10n);
      },
    );
  }
}

class _Band extends StatelessWidget {
  const _Band({
    required this._isStacked,
    required this._points,
    required this._l10n,
  });

  final bool _isStacked;
  final List<_Point> _points;
  final Translations _l10n;

  @override
  Widget build(BuildContext context) {
    final l10n = _l10n;

    return Container(
      margin: const EdgeInsets.only(top: 40),
      padding: EdgeInsets.symmetric(
        horizontal: _isStacked ? 22 : 26,
        vertical: _isStacked ? 52 : 64,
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
                style: AppText.display
                    .copyWith(height: 1.1, color: Palette.ink)
                    .ramped(
                      context,
                      _missionRamp,
                      at: Breakpoints.phone,
                      narrower: _missionRampPhone,
                    ),
              ),
              const SizedBox(height: 18),
              Text(
                l10n.home.mission.lede,
                textAlign: TextAlign.center,
                style: AppText.bodyDim.copyWith(
                  fontSize:
                      MediaQuery.sizeOf(context).width <= Breakpoints.phone
                      ? 15
                      : 16,
                  height: 1.7,
                ),
              ),
              const SizedBox(height: 34),
              _Points(isStacked: _isStacked, points: _points),
            ],
          ),
        ),
      ),
    );
  }
}

class _Eyebrow extends StatelessWidget {
  const _Eyebrow({required this._label});

  final String _label;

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
          _label.toUpperCase(),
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
  const _Points({required this._isStacked, required this._points});

  final bool _isStacked;
  final List<_Point> _points;

  @override
  Widget build(BuildContext context) {
    final items = _points
        .map(
          (p) => _PointCard(
            icon: p.icon,
            title: p.title,
            desc: p.desc,
            highlight: p.hi,
          ),
        )
        .toList();

    if (_isStacked) {
      return Column(
        children: items.indexed
            .expand((e) => [if (e.$1 > 0) const SizedBox(height: 14), e.$2])
            .toList(),
      );
    }

    return Row(
      crossAxisAlignment: .start,
      children: items.indexed
          .expand(
            (e) => [
              if (e.$1 > 0) const SizedBox(width: 14),
              Expanded(child: e.$2),
            ],
          )
          .toList(),
    );
  }
}

class _PointCard extends StatelessWidget {
  const _PointCard({
    required this._icon,
    required this._title,
    required this._desc,
    required this._highlight,
  });

  final IconData _icon;
  final String _title;
  final String _desc;
  final bool _highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        gradient: _highlight
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Palette.yellowFill08, Palette.navy2],
              )
            : null,
        borderRadius: AppRadii.brXl,
        border: Border.all(
          color: _highlight ? Palette.lineStrong : Palette.line,
        ),
        boxShadow: _highlight ? primaryShadow : null,
      ),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          GlyphBadge(
            icon: _icon,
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
                  _title,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Palette.ink,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _desc,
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
