import 'package:flutter/material.dart';

/// A rounded rectangle drawn with a dashed edge.
///
/// Flutter's `Border` has no dash, and the design uses one deliberately: a
/// dashed edge marks a surface that is provisional — the Tribunal's vote box is
/// open only until the vote is sealed (design/profile.css:283). A solid border
/// reads as a panel that is simply there.
class DashedBorder extends StatelessWidget {
  const DashedBorder({
    required this.color,
    required this.radius,
    required this.child,
    this.dash = 5,
    this.gap = 4,
    this.width = 1,
    super.key,
  });

  final Color color;
  final BorderRadius radius;
  final Widget child;

  /// Dash and gap in logical pixels, as the CSS reads them.
  final double dash;
  final double gap;
  final double width;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _DashedRectPainter(
        color: color,
        radius: radius,
        dash: dash,
        gap: gap,
        width: width,
      ),
      child: child,
    );
  }
}

class _DashedRectPainter extends CustomPainter {
  const _DashedRectPainter({
    required this.color,
    required this.radius,
    required this.dash,
    required this.gap,
    required this.width,
  });

  final Color color;
  final BorderRadius radius;
  final double dash;
  final double gap;
  final double width;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..strokeWidth = width
      ..style = .stroke;

    final outline = Path()
      ..addRRect(
        radius.toRRect(
          Rect.fromLTWH(
            width / 2,
            width / 2,
            size.width - width,
            size.height - width,
          ),
        ),
      );

    // One metric per subpath — a rounded rectangle is a single closed one, but
    // the loop is what makes this correct for any path handed to it.
    for (final metric in outline.computeMetrics()) {
      // A cursor advancing by dash + gap: `extractPath` needs both ends, so
      // there is no iterator form of this.
      var start = 0.0;

      while (start < metric.length) {
        final end = (start + dash).clamp(0.0, metric.length);

        canvas.drawPath(metric.extractPath(start, end), paint);

        start = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedRectPainter old) =>
      old.color != color ||
      old.radius != radius ||
      old.dash != dash ||
      old.gap != gap ||
      old.width != width;
}
