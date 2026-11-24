import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/rating_chart_model.dart';

/// One line in the rating chart (EG-812): a mode, the rating it entered the
/// window on, a point per day it was played in the window, and where it
/// stands now.
typedef ChartSeries = ({
  /// The stable mode key — the point and end-label keys are built from it.
  String name,

  /// The mode as the viewer reads it.
  String label,
  Color color,
  int? baseline,
  List<RatingDayPoint> points,
  int current,
});

/// Which point the pointer or a tap is on.
typedef _Hover = ({int series, int point});

/// The rating line chart: a y-axis fitted to what it draws, ticks along the
/// x-axis that follow the period, a point on every day there were rated games
/// — hovered or tapped, it says the day, its games and the rating move — and
/// the current value at the end of each line.
///
/// Laid out in absolute coordinates and in day slots: day `i` of the window
/// is centred in the `i`th of `window.days` equal slots between [insetLeft]
/// and [insetRight], the same slots the activity strip beneath it divides its
/// width into, so a point always stands over its own day's bar. A time axis
/// runs left to right in every language, so none of this is mirrored.
class RatingChart extends HookWidget {
  const RatingChart({
    super.key,
    required this.series,
    required this.window,
    required this.range,
    this.height = 210,
    this.hasArea = false,
  });

  /// Room for the y-axis labels.
  static const double insetLeft = 40;

  /// Room for the value label at the end of each line.
  static const double insetRight = 48;

  static const double _insetTop = 12;
  static const double _insetBottom = 22;

  final List<ChartSeries> series;
  final RatingWindow window;
  final RatingRange range;
  final double height;
  final bool hasArea;

  /// The y-axis the lines are drawn on: fitted to every value the chart has
  /// to show, the current values at the line ends included.
  RatingAxis get axis => fitRatingAxis([
    for (final s in series) ...[
      ?s.baseline,
      ...s.points.map((p) => p.rating),
      s.current,
    ],
  ]);

  @override
  Widget build(BuildContext context) {
    final hovered = useState<_Hover?>(null);
    final t = context.t.user.profile.chart;
    final axis = this.axis;

    return SizedBox(
      height: height,
      width: double.infinity,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final geometry = _Geometry(
            size: Size(constraints.maxWidth, height),
            window: window,
            axis: axis,
          );

          final hover = hovered.value;
          final hoveredSeries = hover == null || hover.series >= series.length
              ? null
              : series[hover.series];

          final hoveredPoint =
              hoveredSeries == null ||
                  hover!.point >= hoveredSeries.points.length
              ? null
              : hoveredSeries.points[hover.point];

          return Stack(
            clipBehavior: .none,
            children: [
              Positioned.fill(
                child: CustomPaint(
                  painter: _ChartPainter(
                    series: series,
                    geometry: geometry,
                    ticks: ratingTicks(range, window),
                    isMonthly: range.isMonthly,
                    hasArea: hasArea && series.length == 1,
                    todayLabel: t.today,
                    hoveredDay: hoveredPoint?.day,
                  ),
                ),
              ),
              for (final (si, s) in series.indexed)
                for (final (pi, p) in s.points.indexed)
                  Positioned(
                    left: geometry.xOfDay(p.day) - _PointDot.extent / 2,
                    top: geometry.yOf(p.rating) - _PointDot.extent / 2,
                    child: _PointDot(
                      key: ValueKey('rating-point-${s.name}-${_iso(p.day)}'),
                      color: s.color,
                      isActive: hover == (series: si, point: pi),
                      onEnter: () => hovered.value = (series: si, point: pi),
                      onExit: () => hovered.value = null,
                      onTap: () =>
                          hovered.value = hover == (series: si, point: pi)
                          ? null
                          : (series: si, point: pi),
                    ),
                  ),
              for (final (s, y) in _endLabelTops(geometry))
                Positioned(
                  left: geometry.right + 6,
                  top: y,
                  child: _EndLabel(
                    key: ValueKey('rating-end-${s.name}'),
                    value: s.current,
                    color: s.color,
                  ),
                ),
              if (hoveredSeries != null && hoveredPoint != null)
                _tooltipAt(
                  geometry,
                  _PointTooltip(
                    title: series.length > 1
                        ? '${hoveredSeries.label} · ${_date(hoveredPoint.day)}'
                        : _date(hoveredPoint.day),
                    games: t.ratedGames(n: hoveredPoint.games),
                    change: hoveredPoint.change,
                  ),
                  hoveredPoint,
                ),
            ],
          );
        },
      ),
    );
  }

  /// Where each end label goes: beside its line's last value, nudged apart
  /// where two lines finish too close to read.
  List<(ChartSeries, double)> _endLabelTops(_Geometry geometry) {
    final sorted = [...series]
      ..sort(
        (a, b) => geometry.yOf(a.current).compareTo(geometry.yOf(b.current)),
      );

    final tops = <(ChartSeries, double)>[];

    for (final s in sorted) {
      final wanted = geometry.yOf(s.current) - _EndLabel.height / 2;
      final floor = tops.isEmpty
          ? -double.infinity
          : tops.last.$2 + _EndLabel.height + 2;

      tops.add((s, math.max(wanted, floor)));
    }

    return tops;
  }

  /// The tooltip above its point, or below it near the top, kept inside the
  /// chart horizontally.
  ///
  /// A helper rather than a widget class: what it returns is a `Positioned`
  /// placed by the geometry this very build computed, and nothing about it
  /// would be reused or skipped on a rebuild.
  Widget _tooltipAt(_Geometry geometry, Widget tooltip, RatingDayPoint point) {
    final x = geometry.xOfDay(point.day);
    final y = geometry.yOf(point.rating);
    final left = (x - _PointTooltip.width / 2)
        .clamp(0, math.max(0, geometry.size.width - _PointTooltip.width))
        .toDouble();

    return Positioned(
      left: left,
      top: y > 64 ? y - 60 : y + 12,
      child: IgnorePointer(child: tooltip),
    );
  }
}

String _iso(DateTime day) => day.toIso8601String().substring(0, 10);

String _date(DateTime day) => appDate('MMM d').format(day);

/// A rating move as the card writes it: `▲12`, `▼7`, or `±0`.
String ratingMove(int change) => change > 0
    ? '▲$change'
    : change < 0
    ? '▼${-change}'
    : '±0';

/// The chart's coordinate system, shared by the painter and the widgets laid
/// over it.
class _Geometry {
  _Geometry({required this.size, required this.window, required this.axis});

  final Size size;
  final RatingWindow window;
  final RatingAxis axis;

  double get left => RatingChart.insetLeft;

  double get right => math.max(left + 1, size.width - RatingChart.insetRight);

  double get top => RatingChart._insetTop;

  double get bottom =>
      math.max(top + 1, size.height - RatingChart._insetBottom);

  double get _slot => (right - left) / window.days;

  double xOfDay(DateTime day) => left + (window.indexOf(day) + 0.5) * _slot;

  double yOf(num rating) {
    final span = math.max(1, axis.max - axis.min);

    return top + (1 - (rating - axis.min) / span) * (bottom - top);
  }

  /// A line through [s]: in from the left edge at the rating it entered the
  /// window on, through each day it was played, out to the right edge at
  /// where it stands now.
  List<Offset> line(ChartSeries s) => [
    if (s.baseline case final baseline?) Offset(left, yOf(baseline)),
    ...s.points.map((p) => Offset(xOfDay(p.day), yOf(p.rating))),
    Offset(right, yOf(s.current)),
  ];
}

class _ChartPainter extends CustomPainter {
  _ChartPainter({
    required this.series,
    required this.geometry,
    required this.ticks,
    required this.isMonthly,
    required this.hasArea,
    required this.todayLabel,
    required this.hoveredDay,
  });

  final List<ChartSeries> series;
  final _Geometry geometry;
  final List<DateTime> ticks;
  final bool isMonthly;
  final bool hasArea;
  final String todayLabel;
  final DateTime? hoveredDay;

  /// Least room between two date labels before the older one is dropped.
  static const double _labelGap = 12;

  @override
  void paint(Canvas canvas, Size size) {
    _paintGrid(canvas);
    _paintXLabels(canvas);

    if (hoveredDay case final day?) {
      final x = geometry.xOfDay(day);

      canvas.drawLine(
        Offset(x, geometry.top),
        Offset(x, geometry.bottom),
        Paint()
          ..color = Palette.line
          ..strokeWidth = 1,
      );
    }

    if (hasArea) _paintArea(canvas, series.single);

    for (final s in series) {
      _paintLine(canvas, s);
    }
  }

  void _paintGrid(Canvas canvas) {
    final axis = geometry.axis;
    final grid = Paint()
      ..color = Palette.line.withValues(alpha: .07)
      ..strokeWidth = 1;

    for (final value in Iterable<int>.generate(
      (axis.max - axis.min) ~/ axis.step + 1,
      (k) => axis.min + k * axis.step,
    )) {
      final y = geometry.yOf(value);

      canvas.drawLine(
        Offset(geometry.left, y),
        Offset(geometry.right, y),
        grid,
      );

      final label = _text(
        '$value',
        AppText.statusLabel.copyWith(fontSize: 9.5, color: Palette.inkFaint),
      );

      label.paint(
        canvas,
        Offset(geometry.left - 7 - label.width, y - label.height / 2),
      );
    }
  }

  /// Imperative because each label's room depends on the one drawn before it.
  void _paintXLabels(Canvas canvas) {
    final last = geometry.window.last;
    var previousLeft = double.infinity;

    // Right to left, so today's label always survives the thinning and the
    // ones that give way are the oldest.
    for (final day in ticks.reversed) {
      final label = _text(
        !isMonthly && day == last
            ? todayLabel
            : appDate(isMonthly ? 'MMM' : 'MMM d').format(day),
        AppText.captionMedium.copyWith(fontSize: 10),
      );

      final centre = geometry.xOfDay(day);
      final left = (centre - label.width / 2)
          .clamp(0, math.max(0, geometry.size.width - label.width))
          .toDouble();

      if (left + label.width + _labelGap > previousLeft) continue;

      label.paint(canvas, Offset(left, geometry.size.height - label.height));

      previousLeft = left;
    }
  }

  void _paintArea(Canvas canvas, ChartSeries s) {
    final points = geometry.line(s);

    if (points.length < 2) return;

    final path = Path()..moveTo(points.first.dx, geometry.bottom);

    for (final p in points) {
      path.lineTo(p.dx, p.dy);
    }

    path
      ..lineTo(points.last.dx, geometry.bottom)
      ..close();

    canvas.drawPath(
      path,
      Paint()
        ..shader =
            LinearGradient(
              begin: .topCenter,
              end: .bottomCenter,
              colors: [
                s.color.withValues(alpha: .24),
                s.color.withValues(alpha: 0),
              ],
            ).createShader(
              Rect.fromLTRB(
                geometry.left,
                geometry.top,
                geometry.right,
                geometry.bottom,
              ),
            ),
    );
  }

  void _paintLine(Canvas canvas, ChartSeries s) {
    final points = geometry.line(s);
    final path = Path()..moveTo(points.first.dx, points.first.dy);

    points.skip(1).forEach((p) => path.lineTo(p.dx, p.dy));

    canvas.drawPath(
      path,
      Paint()
        ..color = s.color.withValues(alpha: .95)
        ..strokeWidth = 2
        ..style = .stroke
        ..strokeJoin = .round
        ..strokeCap = .round,
    );
  }

  TextPainter _text(String text, TextStyle style) => TextPainter(
    text: TextSpan(text: text, style: style),
    textDirection: .ltr,
  )..layout();

  @override
  bool shouldRepaint(_ChartPainter old) =>
      old.series != series ||
      old.geometry.size != geometry.size ||
      old.geometry.window != geometry.window ||
      old.geometry.axis != geometry.axis ||
      old.hasArea != hasArea ||
      old.hoveredDay != hoveredDay;
}

/// A day's point on a line. The hit target is larger than the dot, so a
/// finger can find it; touch has no hover, so a tap opens it too.
class _PointDot extends StatelessWidget {
  const _PointDot({
    super.key,
    required this.color,
    required this.isActive,
    required this.onEnter,
    required this.onExit,
    required this.onTap,
  });

  static const double extent = 18;

  final Color color;
  final bool isActive;
  final VoidCallback onEnter;
  final VoidCallback onExit;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dot = isActive ? 10.0 : 7.0;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => onEnter(),
      onExit: (_) => onExit(),
      child: GestureDetector(
        behavior: .opaque,
        onTap: onTap,
        child: SizedBox.square(
          dimension: extent,
          child: Center(
            child: Container(
              width: dot,
              height: dot,
              decoration: BoxDecoration(
                color: color,
                shape: .circle,
                border: Border.all(color: Palette.navy2, width: 1.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The current value, at the end of its line.
class _EndLabel extends StatelessWidget {
  const _EndLabel({super.key, required this.value, required this.color});

  static const double height = 18;

  final int value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 5),
      alignment: .center,
      decoration: BoxDecoration(
        color: color.withValues(alpha: .18),
        borderRadius: AppRadii.brSm,
      ),
      child: Text(
        '$value',
        style: AppText.captionStrong.copyWith(fontSize: 10.5, color: color),
      ),
    );
  }
}

/// What a point says: its day, how many rated games moved it, and how far.
class _PointTooltip extends StatelessWidget {
  const _PointTooltip({
    required this.title,
    required this.games,
    required this.change,
  });

  static const double width = 172;

  final String title;
  final String games;
  final int? change;

  @override
  Widget build(BuildContext context) {
    final change = this.change;

    return Container(
      key: const ValueKey('rating-point-tooltip'),
      width: width,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: Palette.navy3,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.lineStrong),
      ),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .start,
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: .ellipsis,
            style: AppText.captionStrong,
          ),
          const SizedBox(height: 2),
          Row(
            children: [
              Flexible(
                child: Text(
                  games,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.captionMedium,
                ),
              ),
              if (change != null) ...[
                const SizedBox(width: 6),
                Text(
                  ratingMove(change),
                  style: AppText.captionStrong.copyWith(
                    color: change > 0
                        ? Palette.green
                        : change < 0
                        ? Palette.red
                        : Palette.inkDim,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
