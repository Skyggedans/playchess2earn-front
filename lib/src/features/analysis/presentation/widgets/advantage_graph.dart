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

    for (var i = 0; i < moves.length; i++) {
      final point = Offset(xAt(i), yAt(moves[i]));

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

  void _drawDashedLine(Canvas canvas, Offset from, Offset to) {
    final paint = Paint()
      ..strokeWidth = 1
      ..color = Palette.lineStrong;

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
