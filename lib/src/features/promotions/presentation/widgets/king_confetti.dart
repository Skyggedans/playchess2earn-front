import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The King promotion's celebration (EG-815): a single fall of confetti over
/// [_child], once. Nothing loops, and with reduced motion it is the child
/// alone.
class KingConfetti extends StatelessWidget {
  const KingConfetti({super.key, required this._child});

  final Widget _child;

  @override
  Widget build(BuildContext context) {
    if (MediaQuery.disableAnimationsOf(context)) return _child;

    return Stack(
      children: [
        _child,
        Positioned.fill(
          child: IgnorePointer(
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 2200),
              builder: (context, progress, _) => CustomPaint(
                key: const ValueKey('promotion-king-confetti'),
                painter: _ConfettiPainter(progress: progress),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _ConfettiPainter extends CustomPainter {
  const _ConfettiPainter({required this.progress});

  final double progress;

  static const _colors = [
    Palette.yellow,
    Palette.medalGold,
    Palette.blueBright,
    Palette.green,
    Palette.redSoft,
    Palette.ink,
  ];

  static const _pieces = 56;

  @override
  void paint(Canvas canvas, Size size) {
    if (progress >= 1) return;

    // Seeded, so every frame draws the same pieces further along.
    final random = math.Random(815);
    final fade = progress < 0.75 ? 1.0 : (1 - progress) / 0.25;

    for (final index in Iterable<int>.generate(_pieces)) {
      final x = random.nextDouble() * size.width;
      final drift = (random.nextDouble() - 0.5) * 60;
      final speed = 0.6 + random.nextDouble() * 0.8;
      final spin = random.nextDouble() * math.pi * 4;
      final y = -12 + (size.height + 24) * math.min(1, progress * speed);
      final paint = Paint()
        ..color = _colors[index % _colors.length].withValues(alpha: fade);

      canvas
        ..save()
        ..translate(x + drift * progress, y)
        ..rotate(spin * progress)
        ..drawRect(const Rect.fromLTWH(-4, -2, 8, 4), paint)
        ..restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
