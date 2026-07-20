import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/domain/entities/trophy.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/trophy_catalog.dart';

/// The three brushes the mockup's emblems draw with: a filled one (its `p`), a
/// stroked one (its `ps` — width 2, round caps and joins) and the `--medal-ink`
/// secondary that coin, diamond, ticket and shield-check use for inner detail.
class EmblemPaints {
  const EmblemPaints({
    required this.fill,
    required this.stroke,
    required this.ink,
  });

  final Paint fill;
  final Paint stroke;
  final Color ink;
}

typedef EmblemDrawer = void Function(Canvas canvas, EmblemPaints paints);

/// A tiered medal: a metallic disc in the tier's ramp, ringed and lit in the
/// rarity's colour, with the trophy's emblem struck into it.
///
/// A Flutter port of the mockup's `Medal` (design/profile-achievements.jsx). The
/// disc, ring, glow and burst are all parameterised by (tier × rarity × locked)
/// at runtime, which is why this is painted rather than an asset.
class Medal extends StatelessWidget {
  const Medal({
    super.key,
    required this.emblem,
    required this.color,
    this.tier,
    this.rarity = .common,
    this.isLocked = false,
    this.isDone = false,
    this.size = 46,
  });

  final TrophyEmblem emblem;

  /// The rarity colour — the glow, the ring and the burst.
  final Color color;

  /// The tier reached; null (no tier yet) falls back to a flat [color] disc.
  final TrophyTier? tier;

  final TrophyRarity rarity;
  final bool isLocked;

  /// Gold reached — adds the check badge.
  final bool isDone;

  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        clipBehavior: .none,
        children: [
          CustomPaint(
            size: Size.square(size),
            painter: _MedalPainter(
              emblem: emblem,
              color: color,
              tier: tier,
              rarity: rarity,
              isLocked: isLocked,
            ),
          ),
          if (isDone)
            Positioned(right: -2, bottom: 0, child: _MedalCheck(size: size)),
        ],
      ),
    );
  }
}

/// The green "maxed" tick. A widget, not a painted layer: it sits outside the
/// medal's 56-unit box and is a ringed disc around a glyph — both of which a
/// [Positioned] states in a few lines and a painter would have to re-derive.
class _MedalCheck extends StatelessWidget {
  const _MedalCheck({required this.size});

  final double size;

  @override
  Widget build(BuildContext context) {
    final badge = (size * 17 / 56).clamp(12.0, 20.0);

    return Container(
      width: badge,
      height: badge,
      decoration: const BoxDecoration(
        color: Palette.green,
        shape: .circle,
        boxShadow: [
          BoxShadow(color: Palette.navy2, blurRadius: 0, spreadRadius: 2),
        ],
      ),
      child: Icon(
        Icons.check,
        size: badge * 0.72,
        color: const Color(0xFF08210F),
      ),
    );
  }
}

class _MedalPainter extends CustomPainter {
  _MedalPainter({
    required this.emblem,
    required this.color,
    required this.tier,
    required this.rarity,
    required this.isLocked,
  });

  final TrophyEmblem emblem;
  final Color color;
  final TrophyTier? tier;
  final TrophyRarity rarity;
  final bool isLocked;

  // The mockup's viewBox and its geometry, verbatim — everything below is drawn
  // in these units and scaled once, so none of the arithmetic is redone.
  static const double _viewBox = 56;
  static const Offset _center = Offset(28, 26);
  static const double _radius = 16;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _viewBox);

    final hasBurst = rarity == .epic || rarity == .legendary;
    final isLegendary = rarity == .legendary;

    if (isLegendary && !isLocked) _paintLegendaryGlow(canvas);

    if (!isLocked) _paintGlow(canvas);

    if (hasBurst && !isLocked) _paintBurst(canvas, isLegendary: isLegendary);

    _paintRing(canvas);
    _paintDisc(canvas);

    if (!isLocked) _paintHighlight(canvas);

    _paintEmblem(canvas);

    if (isLegendary && !isLocked) _paintSparkles(canvas);

    canvas.restore();
  }

  /// The CSS `drop-shadow(0 0 6px gold@50%)`. Painted rather than wrapped in a
  /// DecoratedBox, whose shadow would trace the box and not the disc.
  void _paintLegendaryGlow(Canvas canvas) {
    final paint = Paint()
      ..color = Palette.yellow.withValues(alpha: 0.5)
      ..maskFilter = const MaskFilter.blur(.normal, 3);

    canvas.drawCircle(_center, _radius + 2.5, paint);
  }

  void _paintGlow(Canvas canvas) {
    final rect = Rect.fromCircle(center: _center, radius: 26);

    final paint = Paint()
      ..shader = RadialGradient(
        colors: [color.withValues(alpha: 0.55), color.withValues(alpha: 0)],
        stops: const [0, 0.7],
      ).createShader(rect);

    canvas.drawCircle(_center, 26, paint);
  }

  void _paintBurst(Canvas canvas, {required bool isLegendary}) {
    const inner = 19.0;
    const outer = 25.0;

    final paint = Paint()
      ..color = color.withValues(alpha: isLegendary ? 0.9 : 0.6)
      ..strokeWidth = isLegendary ? 2.4 : 1.6
      ..strokeCap = .round;

    for (final i in Iterable<int>.generate(12)) {
      final angle = (i / 12) * math.pi * 2;
      final direction = Offset(math.cos(angle), math.sin(angle));

      canvas.drawLine(
        _center + direction * inner,
        _center + direction * outer,
        paint,
      );
    }
  }

  void _paintRing(Canvas canvas) {
    const ringRadius = _radius + 2.5;

    final paint = Paint()
      ..style = .stroke
      ..strokeWidth = 2.5;

    if (isLocked) {
      paint.color = Palette.inkFaint.withValues(alpha: 0.4);
    } else {
      paint.shader = LinearGradient(
        begin: .topCenter,
        end: .bottomCenter,
        colors: [color.withValues(alpha: 0.95), color.withValues(alpha: 0.5)],
      ).createShader(Rect.fromCircle(center: _center, radius: ringRadius));
    }

    canvas.drawCircle(_center, ringRadius, paint);
  }

  void _paintDisc(Canvas canvas) {
    // An untiered medal has no ramp to show, so it reads as a flat rarity disc.
    final ramp = isLocked
        ? lockedRamp
        : tierRamp[tier] ?? [color, color, color];

    final paint = Paint()
      ..shader = LinearGradient(
        begin: .topCenter,
        end: .bottomCenter,
        colors: ramp,
        stops: const [0, 0.48, 1],
      ).createShader(Rect.fromCircle(center: _center, radius: _radius));

    canvas.drawCircle(_center, _radius, paint);
  }

  void _paintHighlight(Canvas canvas) {
    final rect = Rect.fromCenter(
      center: _center - const Offset(0, 6),
      width: (_radius - 4) * 2,
      height: (_radius - 9) * 2,
    );

    canvas.drawOval(
      rect,
      Paint()..color = Colors.white.withValues(alpha: 0.18),
    );
  }

  /// The emblem is authored in a 0 0 24 24 box and drawn at 22 units, centred.
  void _paintEmblem(Canvas canvas) {
    final ink = isLocked
        ? Palette.inkFaint.withValues(alpha: 0.7)
        : _emblemInk.withValues(alpha: 0.92);

    canvas.save();
    canvas.translate(_center.dx - 11, _center.dy - 11);
    canvas.scale(22 / 24);

    final paints = EmblemPaints(
      fill: Paint()
        ..color = ink
        ..style = .fill
        ..isAntiAlias = true,
      stroke: Paint()
        ..color = ink
        ..style = .stroke
        ..strokeWidth = 2
        ..strokeCap = .round
        ..strokeJoin = .round
        ..isAntiAlias = true,
      ink: isLocked ? Palette.inkFaint : _emblemInk,
    );

    (emblemDrawers[emblem] ?? _drawCup)(canvas, paints);

    canvas.restore();
  }

  /// Silver, gold and untiered discs are light, so the emblem is struck dark;
  /// bronze is dark enough to take white. The mockup's `--medal-ink`, which both
  /// the emblem and its secondary detail draw with.
  Color get _emblemInk => tier == null || tier == .silver || tier == .gold
      ? medalInkDark
      : medalInkLight;

  void _paintSparkles(Canvas canvas) {
    final paint = Paint()..color = Colors.white.withValues(alpha: 0.95);

    final star = Path()
      ..moveTo(44, 12)
      ..lineTo(44.8, 14)
      ..lineTo(46.8, 14.8)
      ..lineTo(44.8, 15.6)
      ..lineTo(44, 17.6)
      ..lineTo(43.2, 15.6)
      ..lineTo(41.2, 14.8)
      ..lineTo(43.2, 14)
      ..close();

    canvas.drawPath(star, paint);
    canvas.drawCircle(
      const Offset(13, 15),
      1,
      Paint()..color = Colors.white.withValues(alpha: 0.8),
    );
  }

  @override
  bool shouldRepaint(_MedalPainter old) =>
      old.emblem != emblem ||
      old.color != color ||
      old.tier != tier ||
      old.rarity != rarity ||
      old.isLocked != isLocked;
}

// ---------------------------------------------------------------------------
// Emblems — ports of the mockup's <Emblem> SVGs, in their own 0 0 24 24 space.
//
// Drawers rather than a map of SVG path strings: Dart has no path-data parser
// (that would mean a new dependency plus a parse per paint), several of these
// are not paths at all (grid is four rects, people is circles, podium is bars),
// and a path string cannot carry which of the three brushes to use.
// ---------------------------------------------------------------------------

const Map<TrophyEmblem, EmblemDrawer> emblemDrawers = {
  TrophyEmblem.climber: _drawClimber,
  TrophyEmblem.flame: _drawFlame,
  TrophyEmblem.sword: _drawSword,
  TrophyEmblem.infinity: _drawInfinity,
  TrophyEmblem.grid: _drawGrid,
  TrophyEmblem.moon: _drawMoon,
  TrophyEmblem.coin: _drawCoin,
  TrophyEmblem.diamond: _drawDiamond,
  TrophyEmblem.chartUp: _drawChartUp,
  TrophyEmblem.ticket: _drawTicket,
  TrophyEmblem.podium: _drawPodium,
  TrophyEmblem.cup: _drawCup,
  TrophyEmblem.people: _drawPeople,
  TrophyEmblem.duo: _drawDuo,
  TrophyEmblem.swords: _drawSwords,
  TrophyEmblem.personPlus: _drawPersonPlus,
  TrophyEmblem.shieldCheck: _drawShieldCheck,
  TrophyEmblem.handshake: _drawHandshake,
  TrophyEmblem.gavel: _drawGavel,
};

void _drawClimber(Canvas canvas, EmblemPaints p) {
  final peak = Path()
    ..moveTo(3, 20)
    ..lineTo(21, 20)
    ..lineTo(15, 8)
    ..lineTo(12, 13)
    ..lineTo(10, 10)
    ..close();

  canvas.drawPath(peak, p.fill);
  canvas.drawCircle(const Offset(17.5, 5.5), 2, p.fill);
}

void _drawFlame(Canvas canvas, EmblemPaints p) {
  final flame = Path()
    ..moveTo(13, 2)
    ..relativeCubicTo(0.6, 4, -1.2, 5.7, -2.7, 7.2)
    ..cubicTo(9, 10.5, 7.5, 12, 7.5, 15)
    ..arcToPoint(const Offset(18.5, 15), radius: const Radius.circular(5.5))
    ..cubicTo(18.5, 12.8, 17.5, 11.1, 16.1, 9.6)
    ..relativeCubicTo(0.2, 1.6, -0.5, 2.7, -1.7, 3.3)
    ..cubicTo(15.4, 9.5, 14.1, 4.9, 13, 2)
    ..close();

  canvas.drawPath(flame, p.fill);
}

void _drawSword(Canvas canvas, EmblemPaints p) {
  final blade = Path()
    ..moveTo(14.5, 4)
    ..lineTo(20, 4)
    ..lineTo(20, 9.5)
    ..lineTo(8, 21)
    ..lineTo(5, 18)
    ..lineTo(16.5, 6);

  final hilt = Path()
    ..moveTo(4, 14)
    ..lineTo(10, 20)
    ..moveTo(6.5, 16.5)
    ..lineTo(3, 20)
    ..moveTo(7.5, 17.5)
    ..lineTo(4, 21);

  canvas.drawPath(blade, p.stroke);
  canvas.drawPath(hilt, p.stroke);
}

void _drawInfinity(Canvas canvas, EmblemPaints p) {
  final loop = Path()
    ..moveTo(6.5, 9)
    ..arcToPoint(
      const Offset(6.5, 15),
      radius: const Radius.circular(3),
      clockwise: false,
    )
    ..cubicTo(8.5, 15, 9.5, 13.5, 12, 12)
    ..cubicTo(14.5, 10.5, 15.5, 9, 17.5, 9)
    ..arcToPoint(const Offset(17.5, 15), radius: const Radius.circular(3))
    ..cubicTo(15.5, 15, 14.5, 13.5, 12, 12)
    ..cubicTo(9.5, 10.5, 8.5, 9, 6.5, 9)
    ..close();

  canvas.drawPath(loop, p.stroke);
}

void _drawGrid(Canvas canvas, EmblemPaints p) {
  const radius = Radius.circular(1.6);

  for (final origin in const [
    Offset(3, 3),
    Offset(13.5, 3),
    Offset(3, 13.5),
    Offset(13.5, 13.5),
  ]) {
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(origin.dx, origin.dy, 7.5, 7.5),
        radius,
      ),
      p.fill,
    );
  }
}

void _drawMoon(Canvas canvas, EmblemPaints p) {
  final crescent = Path()
    ..moveTo(20, 14.5)
    ..arcToPoint(
      const Offset(9.5, 4),
      radius: const Radius.circular(8),
      clockwise: false,
    )
    ..arcToPoint(
      const Offset(20, 14.5),
      radius: const Radius.circular(8),
      largeArc: true,
    )
    ..close();

  canvas.drawPath(crescent, p.fill);
  canvas.drawCircle(const Offset(17, 5), 1.2, p.fill);
  canvas.drawCircle(const Offset(20, 8), 0.9, p.fill);
}

void _drawCoin(Canvas canvas, EmblemPaints p) {
  canvas.drawCircle(const Offset(12, 12), 9, p.fill);

  // The one genuinely typographic glyph: a painter cannot host a Text child at
  // an arbitrary transform, so the $ is laid out directly.
  final painter = TextPainter(
    text: TextSpan(
      text: r'$',
      style: TextStyle(
        color: p.ink,
        fontSize: 11,
        fontWeight: .w900,
        fontFamily: 'Lato',
        height: 1,
      ),
    ),
    textDirection: .ltr,
  )..layout();

  painter.paint(
    canvas,
    const Offset(12, 12) - painter.size.center(Offset.zero),
  );
}

void _drawDiamond(Canvas canvas, EmblemPaints p) {
  final gem = Path()
    ..moveTo(5, 3)
    ..lineTo(19, 3)
    ..lineTo(22, 8)
    ..lineTo(12, 21)
    ..lineTo(2, 8)
    ..close();

  canvas.drawPath(gem, p.fill);

  final facets = Path()
    ..moveTo(2, 8)
    ..lineTo(22, 8)
    ..moveTo(9, 3)
    ..lineTo(7, 8)
    ..lineTo(12, 21)
    ..moveTo(15, 3)
    ..lineTo(17, 8)
    ..lineTo(12, 21);

  final facetPaint = Paint()
    ..color = p.ink.withValues(alpha: 0.5)
    ..style = .stroke
    ..strokeWidth = 1
    ..isAntiAlias = true;

  canvas.drawPath(facets, facetPaint);
}

void _drawChartUp(Canvas canvas, EmblemPaints p) {
  final line = Path()
    ..moveTo(4, 17)
    ..lineTo(9, 12)
    ..lineTo(12, 15)
    ..lineTo(19, 7);

  final arrow = Path()
    ..moveTo(15, 7)
    ..lineTo(20, 7)
    ..lineTo(20, 12);

  canvas.drawPath(line, p.stroke);
  canvas.drawPath(arrow, p.stroke);
}

void _drawTicket(Canvas canvas, EmblemPaints p) {
  final ticket = Path()
    ..moveTo(3, 8)
    ..arcToPoint(const Offset(5, 6), radius: const Radius.circular(2))
    ..lineTo(19, 6)
    ..arcToPoint(const Offset(21, 8), radius: const Radius.circular(2))
    ..arcToPoint(
      const Offset(21, 12),
      radius: const Radius.circular(2),
      clockwise: false,
    )
    ..arcToPoint(const Offset(19, 14), radius: const Radius.circular(2))
    ..lineTo(5, 14)
    ..arcToPoint(const Offset(3, 12), radius: const Radius.circular(2))
    ..arcToPoint(
      const Offset(3, 8),
      radius: const Radius.circular(2),
      clockwise: false,
    )
    ..close();

  canvas.drawPath(ticket, p.fill);

  final perforation = Paint()
    ..color = p.ink
    ..style = .stroke
    ..strokeWidth = 1.4
    ..isAntiAlias = true;

  // strokeDasharray "2 2" — Flutter has no dash support, so the dashes are the
  // segments themselves.
  for (final y in const [6.0, 10.0, 14.0]) {
    canvas.drawLine(Offset(14, y), Offset(14, y + 2), perforation);
  }
}

void _drawPodium(Canvas canvas, EmblemPaints p) {
  const radius = Radius.circular(1);

  for (final bar in const [
    Rect.fromLTWH(9, 4, 6, 17),
    Rect.fromLTWH(2, 10, 6, 11),
    Rect.fromLTWH(16, 8, 6, 13),
  ]) {
    canvas.drawRRect(RRect.fromRectAndRadius(bar, radius), p.fill);
  }
}

void _drawCup(Canvas canvas, EmblemPaints p) {
  final cup = Path()
    ..moveTo(7, 4)
    ..lineTo(17, 4)
    ..lineTo(17, 6)
    ..lineTo(20, 6)
    ..lineTo(20, 8)
    ..arcToPoint(const Offset(16, 12), radius: const Radius.circular(4))
    ..cubicTo(15.4, 12.7, 14.7, 13.2, 14, 13.6)
    ..lineTo(14, 17)
    ..lineTo(17, 17)
    ..lineTo(17, 19)
    ..lineTo(7, 19)
    ..lineTo(7, 17)
    ..lineTo(10, 17)
    ..lineTo(10, 13.6)
    ..cubicTo(9.3, 13.2, 8.6, 12.7, 8, 12)
    ..arcToPoint(const Offset(4, 8), radius: const Radius.circular(4))
    ..lineTo(4, 6)
    ..lineTo(7, 6)
    ..close();

  canvas.drawPath(cup, p.fill);
}

void _drawPeople(Canvas canvas, EmblemPaints p) {
  canvas.drawCircle(const Offset(9, 8), 3.2, p.fill);

  final body = Path()
    ..moveTo(3, 20)
    ..cubicTo(3, 16.7, 5.7, 15, 9, 15)
    ..cubicTo(12.3, 15, 15, 16.7, 15, 20)
    ..close();

  canvas.drawPath(body, p.fill);
  canvas.drawCircle(const Offset(17, 9), 2.6, p.fill);

  final second = Path()
    ..moveTo(15.5, 14.5)
    ..cubicTo(18.5, 14.7, 21, 16.2, 21, 19)
    ..lineTo(17, 19)
    ..close();

  canvas.drawPath(second, Paint()..color = p.fill.color.withValues(alpha: 0.8));
}

void _drawDuo(Canvas canvas, EmblemPaints p) {
  final left = Path()
    ..moveTo(7, 4)
    ..arcToPoint(const Offset(9, 7.2), radius: const Radius.circular(2.2))
    ..cubicTo(10, 7.7, 10.3, 8.8, 10, 10)
    ..lineTo(4, 10)
    ..cubicTo(3.7, 8.8, 4, 7.7, 5, 7.2)
    ..arcToPoint(const Offset(7, 4), radius: const Radius.circular(2.2))
    ..close()
    ..moveTo(6, 11)
    ..lineTo(8, 11)
    ..lineTo(8.6, 17)
    ..lineTo(5.4, 17)
    ..close();

  final right = Path()
    ..moveTo(17, 4)
    ..arcToPoint(const Offset(19, 7.2), radius: const Radius.circular(2.2))
    ..cubicTo(20, 7.7, 20.3, 8.8, 20, 10)
    ..lineTo(14, 10)
    ..cubicTo(13.7, 8.8, 14, 7.7, 15, 7.2)
    ..arcToPoint(const Offset(17, 4), radius: const Radius.circular(2.2))
    ..close()
    ..moveTo(16, 11)
    ..lineTo(18, 11)
    ..lineTo(18.6, 17)
    ..lineTo(15.4, 17)
    ..close();

  canvas.drawPath(left, p.fill);
  canvas.drawPath(right, p.fill);
}

void _drawSwords(Canvas canvas, EmblemPaints p) {
  final blades = Path()
    ..moveTo(5, 4)
    ..lineTo(4, 8)
    ..lineTo(13, 17)
    ..moveTo(19, 4)
    ..lineTo(20, 8)
    ..lineTo(11, 17);

  final hilts = Path()
    ..moveTo(3, 18)
    ..lineTo(6, 21)
    ..moveTo(21, 18)
    ..lineTo(18, 21)
    ..moveTo(14, 14)
    ..lineTo(17, 17)
    ..moveTo(10, 14)
    ..lineTo(7, 17);

  canvas.drawPath(blades, p.stroke);
  canvas.drawPath(hilts, p.stroke);
}

void _drawPersonPlus(Canvas canvas, EmblemPaints p) {
  canvas.drawCircle(const Offset(9, 8), 3.4, p.fill);

  final body = Path()
    ..moveTo(3, 20)
    ..cubicTo(3, 16.6, 5.7, 14.8, 9, 14.8)
    ..cubicTo(10.2, 14.8, 11.3, 15.05, 12.2, 15.5)
    ..arcToPoint(const Offset(15, 20), radius: const Radius.circular(4))
    ..close();

  canvas.drawPath(body, p.fill);

  final plus = Path()
    ..moveTo(19, 9)
    ..lineTo(19, 15)
    ..moveTo(16, 12)
    ..lineTo(22, 12);

  canvas.drawPath(plus, p.stroke);
}

void _drawShieldCheck(Canvas canvas, EmblemPaints p) {
  final shield = Path()
    ..moveTo(12, 2)
    ..lineTo(4, 5)
    ..lineTo(4, 11)
    ..cubicTo(4, 16, 7.4, 19.7, 12, 22)
    ..cubicTo(16.6, 19.7, 20, 16, 20, 11)
    ..lineTo(20, 5)
    ..close();

  canvas.drawPath(shield, p.fill);

  final tick = Path()
    ..moveTo(8.5, 11.5)
    ..lineTo(11, 14)
    ..lineTo(15.5, 9.2);

  final tickPaint = Paint()
    ..color = p.ink
    ..style = .stroke
    ..strokeWidth = 2
    ..strokeCap = .round
    ..strokeJoin = .round
    ..isAntiAlias = true;

  canvas.drawPath(tick, tickPaint);
}

void _drawHandshake(Canvas canvas, EmblemPaints p) {
  final hands = Path()
    ..moveTo(3, 8)
    ..lineTo(7, 6)
    ..lineTo(12, 9)
    ..lineTo(17, 6)
    ..lineTo(21, 8)
    ..lineTo(21, 15)
    ..lineTo(17, 16)
    ..lineTo(13, 13);

  final thumb = Path()
    ..moveTo(12, 9)
    ..lineTo(9.5, 11.5)
    ..arcToPoint(
      const Offset(7.5, 9.5),
      radius: const Radius.circular(1.5),
      clockwise: false,
    )
    ..lineTo(11, 6);

  final cuff = Path()
    ..moveTo(3, 8)
    ..lineTo(3, 15)
    ..lineTo(6, 16);

  canvas.drawPath(hands, p.stroke);
  canvas.drawPath(thumb, p.stroke);
  canvas.drawPath(cuff, p.stroke);
}

void _drawGavel(Canvas canvas, EmblemPaints p) {
  final head = Path()
    ..moveTo(9, 3)
    ..lineTo(15, 9)
    ..lineTo(12.5, 11.5)
    ..lineTo(6.5, 5.5)
    ..close();

  final handle = Path()
    ..moveTo(11, 8)
    ..lineTo(4, 15)
    ..lineTo(6, 17)
    ..lineTo(13, 10)
    ..moveTo(14, 17)
    ..lineTo(22, 17);

  canvas.drawPath(head, p.stroke);
  canvas.drawPath(handle, p.stroke);
}
