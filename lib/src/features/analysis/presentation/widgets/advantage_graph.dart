import 'dart:math';

import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/dialogs/ai_narrative_dialog.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_card.dart';

/// The centipawn advantage curve over the game (white above the line, black
/// below), with a cursor at the current ply; tap or drag (mouse/finger) along
/// the graph to scrub — the board and everything else follow the cursor.
class AdvantageGraph extends StatelessWidget {
  const AdvantageGraph({
    super.key,
    required this.gameId,
    required this.round,
    required this.moves,
    required this.navigation,
  });

  final String gameId;
  final int round;
  final List<MoveAnalysis> moves;
  final AnalysisNavigation navigation;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis;

    return AnalysisCard(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Row(
            mainAxisAlignment: .spaceBetween,
            children: [
              Row(
                spacing: 8,
                children: [
                  const Icon(Icons.show_chart, size: 16, color: Palette.yellow),
                  Text(l10n.advantageTitle, style: AppText.captionStrong),
                ],
              ),
              Row(
                spacing: 4,
                children: [
                  Text(l10n.advantageSubtitle, style: AppText.captionFaint),
                  IconButton(
                    icon: const Icon(Icons.auto_awesome, size: 16),
                    color: Palette.yellow,
                    visualDensity: VisualDensity.compact,
                    padding: EdgeInsets.zero,
                    constraints: const BoxConstraints(),
                    tooltip: l10n.aiAnalysisTooltip,
                    onPressed: () => showDialog<void>(
                      context: context,
                      builder: (_) =>
                          AiNarrativeDialog(gameId: gameId, round: round),
                    ),
                  ),
                ],
              ),
            ],
          ),
          SizedBox(
            height: 96,
            child: LayoutBuilder(
              builder: (context, constraints) {
                void scrubTo(double dx) => navigation.onSeek(
                  _plyFromX(dx, constraints.maxWidth, moves.length),
                );

                // Horizontal drag (not pan) so the surrounding column can still
                // scroll vertically; tap keeps the single-point seek.
                return GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTapDown: (details) => scrubTo(details.localPosition.dx),
                  onHorizontalDragStart: (details) =>
                      scrubTo(details.localPosition.dx),
                  onHorizontalDragUpdate: (details) =>
                      scrubTo(details.localPosition.dx),
                  child: CustomPaint(
                    size: Size(constraints.maxWidth, 96),
                    painter: _AdvantageGraphPainter(
                      moves: moves,
                      currentPly: navigation.currentPly,
                    ),
                  ),
                );
              },
            ),
          ),
          // Named under the curve rather than left as two unexplained dashes.
          if (moves.length > _openingPlies) const _PhaseLegend(),
        ],
      ),
    );
  }

  int _plyFromX(double x, double width, int moveCount) {
    if (moveCount <= 1) {
      return 1;
    }

    final fraction = (x / width).clamp(0.0, 1.0);

    return (fraction * (moveCount - 1)).round() + 1;
  }
}

/// Where the opening ends and the endgame begins, in plies.
///
/// There is no server-side notion of a game's phases, and no single right
/// answer either — this is the usual rough reading, stated here rather than
/// implied by the drawing: the opening is the first twelve full moves, and the
/// endgame is the last quarter of whatever came after it. Deliberately a
/// function of the game's length alone, because the analysis rows carry
/// evaluations rather than material counts, and inferring material from them
/// would be a guess dressed as a measurement.
({int opening, int endgame}) _phaseBoundaries(int plies) {
  final opening = min(_openingPlies, plies);
  final endgame = opening + ((plies - opening) * 3 / 4).round();

  return (opening: opening, endgame: min(endgame, plies));
}

const int _openingPlies = 24;

/// The three phases the markers divide the curve into.
class _PhaseLegend extends StatelessWidget {
  const _PhaseLegend();

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis.phases;

    return Row(
      mainAxisAlignment: .spaceBetween,
      children: [
        Text(
          l10n.opening,
          style: AppText.statusLabel.copyWith(color: Palette.green),
        ),
        Text(
          l10n.middlegame,
          style: AppText.statusLabel.copyWith(color: Palette.yellow),
        ),
        Text(
          l10n.endgame,
          style: AppText.statusLabel.copyWith(color: Palette.inkDim),
        ),
      ],
    );
  }
}

class _AdvantageGraphPainter extends CustomPainter {
  _AdvantageGraphPainter({required this.moves, required this.currentPly});

  final List<MoveAnalysis> moves;
  final int? currentPly;

  static const _cap = 600.0;

  @override
  void paint(Canvas canvas, Size size) {
    if (moves.isEmpty) {
      return;
    }

    final mid = size.height / 2;
    final span = max(1, moves.length - 1);

    double xAt(int index) =>
        moves.length == 1 ? size.width / 2 : index / span * size.width;

    double yAt(MoveAnalysis move) {
      final value = _plotValue(move).clamp(-_cap, _cap);

      return mid - value / _cap * (mid - 6);
    }

    // Build the eval polyline plus a closed area down to the equality line.
    final line = Path();
    final area = Path()..moveTo(0, mid);

    for (final (i, move) in moves.indexed) {
      final point = Offset(xAt(i), yAt(move));

      if (i == 0) {
        line.moveTo(point.dx, point.dy);
      } else {
        line.lineTo(point.dx, point.dy);
      }

      area.lineTo(point.dx, point.dy);
    }

    area.lineTo(size.width, mid);
    area.close();

    // White advantage fills above the mid-line; black below. Clip each half.
    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, 0, size.width, mid));
    canvas.drawPath(
      area,
      Paint()..color = Palette.pieceWhite.withValues(alpha: 0.92),
    );
    canvas.restore();

    canvas.save();
    canvas.clipRect(Rect.fromLTWH(0, mid, size.width, size.height - mid));
    canvas.drawPath(
      area,
      Paint()..color = Palette.navy4.withValues(alpha: 0.95),
    );
    canvas.restore();

    canvas.drawPath(
      line,
      Paint()
        ..style = .stroke
        ..strokeWidth = 1
        ..color = Palette.ink.withValues(alpha: 0.35),
    );

    // Equality line.
    _drawDashedLine(canvas, Offset(0, mid), Offset(size.width, mid));

    // Phase markers. Only worth drawing on a game long enough to have phases —
    // below that the two lines would sit on top of each other and say nothing.
    if (moves.length > _openingPlies) {
      final phases = _phaseBoundaries(moves.length);

      for (final ply in [phases.opening, phases.endgame]) {
        final x = xAt(ply - 1);

        _drawDashedLine(
          canvas,
          Offset(x, 0),
          Offset(x, size.height),
          color: Palette.ink.withValues(alpha: 0.22),
        );
      }
    }

    // Cursor at the current ply.
    final ply = currentPly;

    if (ply != null && ply >= 1 && ply <= moves.length) {
      final index = ply - 1;
      final x = xAt(index);

      canvas.drawLine(
        Offset(x, 0),
        Offset(x, size.height),
        Paint()
          ..strokeWidth = 1.5
          ..color = Palette.yellow,
      );
      canvas.drawCircle(
        Offset(x, yAt(moves[index])),
        3,
        Paint()..color = Palette.yellow,
      );
    }
  }

  double _plotValue(MoveAnalysis move) {
    final mate = move.mate;

    if (mate != null) {
      return mate > 0 ? _cap : -_cap;
    }

    return (move.cp ?? 0).toDouble();
  }

  void _drawDashedLine(
    Canvas canvas,
    Offset from,
    Offset to, {
    Color color = Palette.lineStrong,
  }) {
    final paint = Paint()
      ..strokeWidth = 1
      ..color = color;

    const dash = 3.0;
    const gap = 3.0;
    final total = (to - from).distance;
    final direction = (to - from) / total;
    var drawn = 0.0;

    while (drawn < total) {
      final start = from + direction * drawn;
      final end = from + direction * min(drawn + dash, total);

      canvas.drawLine(start, end, paint);

      drawn += dash + gap;
    }
  }

  @override
  bool shouldRepaint(_AdvantageGraphPainter oldDelegate) =>
      oldDelegate.currentPly != currentPly || oldDelegate.moves != moves;
}
