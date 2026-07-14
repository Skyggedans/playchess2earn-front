import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/text_styles.dart';

/// A circular progress dial: a faint track ring plus a rounded progress arc
/// sweeping clockwise from the top, with the score centred. A Flutter port of
/// the mockup's `Ring` (design/ui.jsx).
class Ring extends StatelessWidget {
  const Ring({
    super.key,
    required this.pct,
    required this.color,
    required this.label,
    this.size = 132,
    this.stroke = 11,
  });

  final double pct;
  final Color color;
  final String label;
  final double size;
  final double stroke;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: CustomPaint(
        painter: _RingPainter(pct: pct, color: color, stroke: stroke),
        child: Center(
          child: Text(
            label,
            style: AppText.bodyStrong.copyWith(fontSize: size * 0.3),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  _RingPainter({required this.pct, required this.color, required this.stroke});

  final double pct;
  final Color color;
  final double stroke;

  static const _track = Color(0x1FF8EFE9); // ink @ 12%

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = (size.width - stroke) / 2;

    final trackPaint = Paint()
      ..color = _track
      ..style = .stroke
      ..strokeWidth = stroke;

    canvas.drawCircle(center, radius, trackPaint);

    final arcPaint = Paint()
      ..color = color
      ..style = .stroke
      ..strokeWidth = stroke
      ..strokeCap = .round;

    final sweep = 2 * math.pi * pct.clamp(0.0, 1.0);

    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      sweep,
      false,
      arcPaint,
    );
  }

  @override
  bool shouldRepaint(_RingPainter old) =>
      old.pct != pct || old.color != color || old.stroke != stroke;
}
