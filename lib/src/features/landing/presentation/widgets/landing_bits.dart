import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';

/// The widest a section's content column grows before it stays centered.
const double landingContentMaxWidth = 1180;

/// A section a caller decides is wide (the demo stand) uses this instead.
const double landingWideMaxWidth = 1280;

/// One promo section: a full-bleed band (navy, or [deep] = darkest navy) with
/// generous vertical rhythm, capping its [child] to a centered content column.
class LandingSection extends StatelessWidget {
  const LandingSection({
    super.key,
    required this._child,
    this._deep = false,
    this._maxWidth = landingContentMaxWidth,
    this._decoration,
  });

  final Widget _child;
  final bool _deep;
  final double _maxWidth;
  final BoxDecoration? _decoration;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.phone);

        return Container(
          width: double.infinity,
          decoration:
              _decoration ??
              BoxDecoration(color: _deep ? Palette.navy0 : Palette.navy1),
          padding: EdgeInsets.symmetric(
            horizontal: 24,
            vertical: isStacked ? 72 : 110,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: _maxWidth),
              child: _child,
            ),
          ),
        );
      },
    );
  }
}

/// The gold "● LABEL" eyebrow that opens every section head.
class LandingEyebrow extends StatelessWidget {
  const LandingEyebrow({
    super.key,
    required this._label,
    this._centered = false,
  });

  final String _label;
  final bool _centered;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      mainAxisAlignment: _centered ? .center : .start,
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
        const SizedBox(width: 10),
        Flexible(
          child: Text(
            _label.toUpperCase(),
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1,
              color: Palette.yellow,
            ),
          ),
        ),
      ],
    );
  }
}

/// Eyebrow + display headline (+ optional lede). [title] is a list of spans so a
/// section can gold-highlight part of the headline; [lede] is the grey sentence
/// under it.
class SectionHead extends StatelessWidget {
  const SectionHead({
    super.key,
    required this._eyebrow,
    required this._title,
    this._lede,
    this._centered = false,
  });

  final String _eyebrow;
  final List<InlineSpan> _title;
  final String? _lede;
  final bool _centered;

  @override
  Widget build(BuildContext context) {
    final align = _centered ? TextAlign.center : TextAlign.start;

    return Column(
      crossAxisAlignment: _centered ? .center : .start,
      children: [
        LandingEyebrow(label: _eyebrow, centered: _centered),
        const SizedBox(height: 18),
        LayoutBuilder(
          builder: (context, constraints) => Text.rich(
            TextSpan(children: _title),
            textAlign: align,
            style: AppText.display.copyWith(
              fontSize: constraints.isNarrowerThan(Breakpoints.phone) ? 34 : 52,
              height: 1.05,
            ),
          ),
        ),
        if (_lede != null) ...[
          const SizedBox(height: 18),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: Text(
              _lede,
              textAlign: align,
              style: AppText.bodyDim.copyWith(fontSize: 17, height: 1.6),
            ),
          ),
        ],
      ],
    );
  }
}

/// A gold-highlighted run inside a [SectionHead] title.
TextSpan goldSpan(String text) => TextSpan(
  text: text,
  style: const TextStyle(color: Palette.yellow),
);

/// Below this width the two CTA buttons stack at one full width.
const double _stackBelow = 420;

/// The recurring CTA pair: a gold "Start playing" and a ghost "Watch a live
/// game" (the latter with a live green dot). Used in the hero and the final CTA.
class LandingCtaButtons extends StatelessWidget {
  const LandingCtaButtons({
    super.key,
    required this._startLabel,
    required this._watchLabel,
    required this._onStart,
    required this._onWatch,
  });

  final String _startLabel;
  final String _watchLabel;
  final VoidCallback _onStart;
  final VoidCallback _onWatch;

  @override
  Widget build(BuildContext context) {
    final start = GoldButton(onPressed: _onStart, child: Text(_startLabel));
    final watch = GhostButton(
      onPressed: _onWatch,
      child: Row(
        mainAxisSize: .min,
        mainAxisAlignment: .center,
        children: [
          const PulsingDot(color: Palette.green, size: 8),
          const SizedBox(width: 8),
          Flexible(child: Text(_watchLabel)),
        ],
      ),
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Too narrow for the pair on one line, a Wrap centred each button on
        // its own width: a short gold one over a wider ghost one, neither
        // lined up with the copy above (EG-834). Stacked, they share a width.
        if (constraints.maxWidth < _stackBelow) {
          return Column(
            crossAxisAlignment: .stretch,
            children: [start, const SizedBox(height: 12), watch],
          );
        }

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          alignment: .center,
          runAlignment: .center,
          children: [start, watch],
        );
      },
    );
  }
}

/// The recurring "gold icon tile + title + body" feature card. [tag] is the
/// small uppercase chip some sections carry at the bottom; [topTag] is the bare
/// gold kicker the anti-cheat cards carry above the title instead.
class LandingInfoCard extends StatelessWidget {
  const LandingInfoCard({
    super.key,
    required this._icon,
    required this._title,
    required this._body,
    this._tag,
    this._topTag,
    this._tagMuted = false,
    this._highlight = false,
    this._accentBar = false,
  });

  final IconData _icon;
  final String _title;
  final String _body;
  final String? _tag;
  final String? _topTag;
  final bool _tagMuted;
  final bool _highlight;
  final bool _accentBar;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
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
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          if (_accentBar) ...[
            Container(
              height: 3,
              width: 60,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Palette.yellow, Colors.transparent],
                ),
              ),
            ),
            const SizedBox(height: 16),
          ],
          GlyphBadge(
            icon: _icon,
            boxSize: 50,
            iconSize: 24,
            background: Palette.yellowFill14,
            radius: const BorderRadius.all(Radius.circular(13)),
          ),
          const SizedBox(height: 16),
          if (_topTag != null) ...[
            Text(
              _topTag.toUpperCase(),
              style: AppText.label.copyWith(color: Palette.yellow),
            ),
            const SizedBox(height: 9),
          ],
          Text(_title, style: AppText.h3.copyWith(fontSize: 19, height: 1.2)),
          const SizedBox(height: 10),
          Text(
            _body,
            style: AppText.bodyDim.copyWith(fontSize: 14, height: 1.6),
          ),
          if (_tag != null) ...[
            const SizedBox(height: 16),
            _CardTag(label: _tag, muted: _tagMuted),
          ],
        ],
      ),
    );
  }
}

class _CardTag extends StatelessWidget {
  const _CardTag({required this._label, required this._muted});

  final String _label;
  final bool _muted;

  @override
  Widget build(BuildContext context) {
    final color = _muted ? Palette.inkFaint : Palette.yellow;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: _muted ? Palette.navy3 : Palette.yellowFill12,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
      ),
      child: Text(
        _label.toUpperCase(),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: .5,
          color: color,
        ),
      ),
    );
  }
}
