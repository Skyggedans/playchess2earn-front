import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Brings the result card in: a short rise out of a slightly smaller, clearer
/// self, so the end of a game arrives rather than switches on.
///
/// Plays once. With animations disabled in the system it is the card and
/// nothing else.
class ResultEntrance extends StatelessWidget {
  const ResultEntrance({super.key, required this._child});

  final Widget _child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return _child;

    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: const Duration(milliseconds: 260),
      curve: Curves.easeOutCubic,
      builder: (context, progress, child) => Opacity(
        opacity: progress,
        child: Transform.scale(scale: 0.94 + 0.06 * progress, child: child),
      ),
      child: _child,
    );
  }
}

/// The mark of a win (EG-733): the trophy sits in a soft glow, and a ring of
/// sparks leaves it once as the card opens.
///
/// Only a win gets it. A loss, a draw and a game merely watched keep the still
/// glyph — a show over a game somebody just lost is the wrong thing to put on.
/// It ends by itself; nothing here loops.
class WinBurst extends StatelessWidget {
  const WinBurst({super.key, required this._color, required this._child});

  final Color _color;
  final Widget _child;

  /// The room the sparks fly in, around a 56 px glyph.
  static const double _extent = 112;

  @override
  Widget build(BuildContext context) {
    final glow = DecoratedBox(
      decoration: BoxDecoration(
        shape: .circle,
        gradient: RadialGradient(
          colors: [_color.withValues(alpha: 0.28), _color.withValues(alpha: 0)],
        ),
      ),
      child: Center(child: _child),
    );

    if (MediaQuery.disableAnimationsOf(context)) {
      return SizedBox.square(dimension: _extent, child: glow);
    }

    return SizedBox.square(
      dimension: _extent,
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 1100),
        curve: Curves.easeOutCubic,
        builder: (context, progress, child) => CustomPaint(
          foregroundPainter: _SparksPainter(progress: progress, color: _color),
          child: Transform.scale(
            // The trophy lands a little large and settles.
            scale: 1 + 0.18 * math.sin(math.pi * math.min(progress * 2, 1)),
            child: child,
          ),
        ),
        child: glow,
      ),
    );
  }
}

/// Twelve short strokes flying outward from the glyph and fading as they go.
class _SparksPainter extends CustomPainter {
  const _SparksPainter({required this.progress, required this.color});

  final double progress;
  final Color color;

  static const _count = 12;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;

    final centre = size.center(Offset.zero);
    final reach = size.shortestSide / 2;

    final paint = Paint()
      ..color = color.withValues(alpha: 1 - progress)
      ..strokeWidth = 2.4
      ..strokeCap = .round;

    for (var spark = 0; spark < _count; spark++) {
      final angle = 2 * math.pi * spark / _count;
      final direction = Offset(math.cos(angle), math.sin(angle));

      // Alternate strokes travel a little less far, so the ring is not a
      // drawn circle.
      final travel = reach * (spark.isEven ? 1 : 0.78);
      final head = 0.38 + 0.62 * progress;
      final tail = math.max(0.38, head - 0.12);

      canvas.drawLine(
        centre + direction * (travel * tail),
        centre + direction * (travel * head),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(_SparksPainter old) =>
      old.progress != progress || old.color != color;
}
