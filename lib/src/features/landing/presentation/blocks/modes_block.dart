import 'package:flutter/material.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/features/landing/presentation/widgets/landing_bits.dart';

/// "One platform, every way to compete." Eight ways to play, two of them
/// featured (gold gradient).
class ModesBlock extends StatelessWidget {
  const ModesBlock({super.key});

  @override
  Widget build(BuildContext context) {
    final t = context.t.landing.modes;

    final cards = <Widget>[
      _ModeCard(
        icon: Icons.grid_view_rounded,
        name: t.classicName,
        desc: t.classicDesc,
      ),
      _ModeCard(icon: Icons.swap_horiz, name: t.crazyName, desc: t.crazyDesc),
      _ModeCard(icon: Icons.shuffle, name: t.c960Name, desc: t.c960Desc),
      _ModeCard(
        icon: Icons.bolt,
        name: t.speedName,
        desc: t.speedDesc,
        tags: [t.speedTag1, t.speedTag2, t.speedTag3],
      ),
      _ModeCard(
        icon: Icons.emoji_events_outlined,
        name: t.tournamentsName,
        desc: t.tournamentsDesc,
        featured: true,
      ),
      _ModeCard(
        icon: Icons.extension_outlined,
        name: t.puzzlesName,
        desc: t.puzzlesDesc,
        onTap: () => const PuzzlesRoute().go(context),
      ),
      _ModeCard(
        icon: Icons.videocam_outlined,
        name: t.watchName,
        desc: t.watchDesc,
      ),
      _ModeCard(
        icon: Icons.view_in_ar_outlined,
        name: t.otbName,
        desc: t.otbDesc,
        featured: true,
      ),
    ];

    return LandingSection(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          SectionHead(
            eyebrow: t.eyebrow,
            title: [TextSpan(text: t.title)],
          ),
          const SizedBox(height: 40),
          AdaptiveColumns(minItemWidth: 230, maxColumns: 4, children: cards),
        ],
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this._icon,
    required this._name,
    required this._desc,
    this._tags = const [],
    this._featured = false,
    this._onTap,
  });

  final IconData _icon;
  final String _name;
  final String _desc;
  final List<String> _tags;
  final bool _featured;

  /// Only the modes that have somewhere to go are interactive. The rest are
  /// still marketing copy, so they must not offer a pointer or a tap target.
  final VoidCallback? _onTap;

  @override
  Widget build(BuildContext context) {
    final card = Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        gradient: _featured
            ? const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Palette.yellowFill08, Palette.navy2],
              )
            : null,
        borderRadius: AppRadii.brLg,
        border: Border.all(
          color: _featured ? Palette.lineStrong : Palette.line,
        ),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          GlyphBadge(
            icon: _icon,
            boxSize: 46,
            iconSize: 22,
            background: Palette.yellowFill14,
            radius: const BorderRadius.all(Radius.circular(12)),
          ),
          const SizedBox(height: 14),
          Text(_name, style: AppText.bodyStrong.copyWith(fontSize: 16)),
          const SizedBox(height: 6),
          Text(
            _desc,
            style: AppText.bodyDim.copyWith(fontSize: 13, height: 1.5),
          ),
          if (_tags.isNotEmpty) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [for (final tag in _tags) _ModeTag(label: tag)],
            ),
          ],
        ],
      ),
    );

    final onTap = _onTap;

    if (onTap == null) return card;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(onTap: onTap, child: card),
    );
  }
}

class _ModeTag extends StatelessWidget {
  const _ModeTag({required this._label});

  final String _label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brSm,
      ),
      child: Text(
        _label,
        style: const TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: Palette.inkDim,
        ),
      ),
    );
  }
}
