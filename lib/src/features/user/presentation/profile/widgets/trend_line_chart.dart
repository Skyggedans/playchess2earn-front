import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// One line in a [TrendLineChart]: a name, colour, the evenly spaced points —
/// `null` where there is none yet — and whether it is drawn dashed.
typedef TrendSeries = ({
  String name,
  Color color,
  List<int?> data,
  bool isDashed,
});

/// A multi-series line chart over evenly spaced points, with a rounded y-axis,
/// one label per point and an optional area fill — the reputation tab's trend.
/// The rating card had its own chart from EG-812 on, drawn on real days. A simplified Flutter port of the
/// mockup's `MultiSpark` — without the hover crosshair/tooltip.
class TrendLineChart extends StatelessWidget {
  const TrendLineChart({
    super.key,
    required this.series,
    required this.dates,
    this.height = 230,
    this.hasArea = false,
  });

  final List<TrendSeries> series;
  final List<String> dates;
  final double height;
  final bool hasArea;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: height,
      width: double.infinity,
      child: CustomPaint(
        painter: _ChartPainter(
          series: series,
          dates: dates,
          hasArea: hasArea,
          todayLabel: context.t.user.profile.chart.today,
        ),
      ),
    );
  }
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.series,
    required this.dates,
    required this.hasArea,
    required this.todayLabel,
  });

  final List<TrendSeries> series;
  final List<String> dates;
  final bool hasArea;
  final String todayLabel;

  static const _padL = 40.0;
  static const _padR = 12.0;
  static const _padT = 12.0;
  static const _padB = 24.0;
  static const _steps = [5, 10, 15, 20, 25, 50, 100, 200];

  @override
  void paint(Canvas canvas, Size size) {
    final visible = series.where((s) => s.data.any((v) => v != null)).toList();

    if (visible.isEmpty) return;

    final all = <int>[
      for (final s in visible)
        for (final v in s.data) ?v,
    ];

    final rawMin = all.reduce((a, b) => a < b ? a : b);
    final rawMax = all.reduce((a, b) => a > b ? a : b);
    final rawSpan = (rawMax - rawMin) == 0 ? 1 : rawMax - rawMin;
    final step = _steps.firstWhere((s) => rawSpan / s <= 6, orElse: () => 200);

    final yMin = (rawMin / step).floor() * step;
    final yMax = (rawMax / step).ceil() * step;
    final span = (yMax - yMin) == 0 ? 1 : yMax - yMin;

    final n = visible.fold<int>(
      0,
      (m, s) => s.data.length > m ? s.data.length : m,
    );

    double xAt(int i) =>
        _padL + (n <= 1 ? 0 : i / (n - 1)) * (size.width - _padL - _padR);

    double yAt(num v) =>
        _padT + (1 - (v - yMin) / span) * (size.height - _padT - _padB);

    _paintGrid(canvas, size, yMin, yMax, step, xAt, yAt);

    if (hasArea && visible.length == 1) {
      _paintArea(canvas, size, visible.first, xAt, yAt);
    }

    for (final s in visible) {
      _paintLine(canvas, s, xAt, yAt);
    }

    _paintXLabels(canvas, size, n, xAt);
  }

  void _paintGrid(
    Canvas canvas,
    Size size,
    int yMin,
    int yMax,
    int step,
    double Function(int) xAt,
    double Function(num) yAt,
  ) {
    final grid = Paint()
      ..color = const Color(0x12F8EFE9)
      ..strokeWidth = 1;

    for (final t in Iterable<int>.generate(
      (yMax - yMin) ~/ step + 1,
      (k) => yMin + k * step,
    )) {
      final y = yAt(t);

      canvas.drawLine(Offset(_padL, y), Offset(size.width - _padR, y), grid);

      final tp = _text(
        '$t',
        AppText.statusLabel.copyWith(fontSize: 9.5, color: Palette.inkFaint),
      );

      tp.paint(canvas, Offset(_padL - 7 - tp.width, y - tp.height / 2));
    }
  }

  void _paintArea(
    Canvas canvas,
    Size size,
    TrendSeries s,
    double Function(int) xAt,
    double Function(num) yAt,
  ) {
    final first = s.data.indexWhere((v) => v != null);

    if (first < 0) return;

    final points = s.data.indexed
        .where((e) => e.$2 != null)
        .map((e) => Offset(xAt(e.$1), yAt(e.$2!)))
        .toList();

    final path = Path()..moveTo(points.first.dx, points.first.dy);

    for (final p in points.skip(1)) {
      path.lineTo(p.dx, p.dy);
    }

    path
      ..lineTo(xAt(s.data.length - 1), size.height - _padB)
      ..lineTo(xAt(first), size.height - _padB)
      ..close();

    final fill = Paint()
      ..shader = LinearGradient(
        begin: .topCenter,
        end: .bottomCenter,
        colors: [s.color.withValues(alpha: .22), s.color.withValues(alpha: 0)],
      ).createShader(Offset.zero & size);

    canvas.drawPath(path, fill);
  }

  void _paintLine(
    Canvas canvas,
    TrendSeries s,
    double Function(int) xAt,
    double Function(num) yAt,
  ) {
    final points = s.data.indexed
        .where((e) => e.$2 != null)
        .map((e) => Offset(xAt(e.$1), yAt(e.$2!)))
        .toList();

    if (points.isEmpty) return;

    final paint = Paint()
      ..color = s.color.withValues(alpha: s.isDashed ? .7 : .95)
      ..strokeWidth = 2
      ..style = .stroke
      ..strokeJoin = .round
      ..strokeCap = .round;

    if (s.isDashed) {
      _drawDashed(canvas, points, paint);
    } else {
      final path = Path()..moveTo(points.first.dx, points.first.dy);

      points.skip(1).forEach((p) => path.lineTo(p.dx, p.dy));

      canvas.drawPath(path, paint);

      canvas.drawCircle(points.last, 2.8, Paint()..color = s.color);
    }
  }

  void _drawDashed(Canvas canvas, List<Offset> points, Paint paint) {
    for (final (i, a) in points.indexed.take(points.length - 1)) {
      final b = points[i + 1];
      final total = (b - a).distance;

      if (total == 0) continue;

      final dir = (b - a) / total;
      var travelled = 0.0;
      var isOn = true;

      while (travelled < total) {
        final len = (isOn ? 3.0 : 6.0).clamp(0, total - travelled).toDouble();

        if (isOn) {
          canvas.drawLine(
            a + dir * travelled,
            a + dir * (travelled + len),
            paint,
          );
        }

        travelled += len;
        isOn = !isOn;
      }
    }
  }

  /// Narrowest a date label may sit before the axis drops one.
  static const double _minLabelSpacing = 64;

  void _paintXLabels(
    Canvas canvas,
    Size size,
    int n,
    double Function(int) xAt,
  ) {
    if (dates.isEmpty) return;

    // One date per _minLabelSpacing of chart, up to the seven the design
    // draws: a phone-width chart drew all seven into an unreadable smear.
    final maxLabels = (size.width / _minLabelSpacing).floor().clamp(2, 7);
    final every = ((n - 1) / (maxLabels - 1)).ceil().clamp(1, n);
    final indices = List.generate(
      (n - 1) ~/ every + 1,
      (k) => (n - 1) - k * every,
    ).reversed.toList();

    for (final i in indices) {
      final label = i == n - 1
          ? todayLabel
          : (i < dates.length ? dates[i] : '');

      if (label.isEmpty) continue;

      final tp = _text(label, AppText.captionMedium.copyWith(fontSize: 10));

      final x = i == 0
          ? xAt(i)
          : i == n - 1
          ? xAt(i) - tp.width
          : xAt(i) - tp.width / 2;

      tp.paint(canvas, Offset(x, size.height - tp.height - 2));
    }
  }

  TextPainter _text(String text, TextStyle style) {
    return TextPainter(
      text: TextSpan(text: text, style: style),
      textDirection: .ltr,
    )..layout();
  }

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.series != series || old.dates != dates || old.hasArea != hasArea;
}
