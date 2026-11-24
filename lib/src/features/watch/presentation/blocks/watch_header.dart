import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

/// The Watch hub masthead: the "Watch live" headline, the lede, and how much
/// is going on — boards live platform-wide and, when the pulse frame has
/// arrived, how many people are watching them.
class WatchHeader extends StatelessWidget {
  const WatchHeader({
    super.key,
    required this._liveCount,
    required this._accent,
    required this._onTweaks,
    this._watching,
  });

  final int _liveCount;
  final Color _accent;
  final VoidCallback _onTweaks;

  /// Null until the pulse arrives: no watcher count is honest then, and a zero
  /// would read as an empty hub.
  final int? _watching;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch;

    return LayoutBuilder(
      builder: (context, constraints) {
        final isStacked = constraints.isNarrowerThan(Breakpoints.phone);

        final heading = Text.rich(
          TextSpan(
            children: [
              TextSpan(text: '${t.titleLead} '),
              TextSpan(
                text: t.titleAccent,
                style: TextStyle(color: _accent),
              ),
            ],
          ),
          style: AppText.display.copyWith(fontSize: isStacked ? 34 : 44),
        );

        final subtitle = Padding(
          padding: const EdgeInsets.only(top: 12),
          child: Text(
            t.subtitle,
            style: AppText.bodyDim.copyWith(fontSize: 15, height: 1.6),
          ),
        );

        final count = Padding(
          padding: EdgeInsets.only(top: isStacked ? 14 : 0),
          child: Row(
            mainAxisSize: .min,
            children: [
              _LiveDot(color: _accent),
              const SizedBox(width: 10),
              // "0 live boards" read as a broken counter (EG-826).
              Text(
                _liveCount == 0 ? t.liveNone : t.liveCount(count: _liveCount),
                style: AppText.captionStrong,
              ),
              if (_watching case final watching?) ...[
                const SizedBox(width: 6),
                Text(
                  '· ${t.watching(count: formatCompactCount(watching))}',
                  style: AppText.captionStrong.copyWith(
                    color: Palette.inkFaint,
                  ),
                ),
              ],
              const SizedBox(width: 12),
              _TweaksButton(accent: _accent, onPressed: _onTweaks),
            ],
          ),
        );

        if (isStacked) {
          return Column(
            crossAxisAlignment: .start,
            children: [heading, subtitle, count],
          );
        }

        return Row(
          crossAxisAlignment: .start,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                children: [heading, subtitle],
              ),
            ),
            const SizedBox(width: 24),
            count,
          ],
        );
      },
    );
  }
}

/// The way into the layout controls, next to the live count because that is
/// where the eye already is when the page feels wrong.
class _TweaksButton extends StatelessWidget {
  const _TweaksButton({required this._accent, required this._onPressed});

  final Color _accent;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: _onPressed,
      tooltip: context.t.watch.tweaks.open,
      visualDensity: VisualDensity.compact,
      // Without this the 48px tap target inflates the masthead's pill row.
      style: const ButtonStyle(tapTargetSize: MaterialTapTargetSize.shrinkWrap),
      icon: Icon(Icons.tune, size: 16, color: _accent),
    );
  }
}

/// The live marker. Green whatever the accent is: it means "in progress", not
/// "this is the hub's colour".
class _LiveDot extends StatelessWidget {
  const _LiveDot({required this._color});

  final Color _color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: Palette.green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: _color.withValues(alpha: 0.18), spreadRadius: 4),
        ],
      ),
    );
  }
}
