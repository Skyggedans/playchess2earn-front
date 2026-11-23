import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/features/game/domain/entities/position_evaluation.dart';

class EvaluationBar extends StatelessWidget {
  const EvaluationBar({
    super.key,
    required this._evaluation,
    required this._height,
    this._width = 18,
  }) : _isHorizontal = false;

  /// A thin bar along the board's edge rather than beside it, White's share
  /// from the start (EG-806): a phone gives the board the width a column
  /// beside it would take.
  const EvaluationBar.horizontal({
    super.key,
    required this._evaluation,
    required double length,
  }) : _height = length,
       _width = horizontalThickness,
       _isHorizontal = true;

  /// How tall [EvaluationBar.horizontal] is, its label included.
  static const horizontalThickness = 14.0;

  final PositionEvaluation? _evaluation;

  /// The bar's length along the board.
  final double _height;

  /// The bar's thickness.
  final double _width;
  final bool _isHorizontal;

  static const _maxCp = 1000;

  double get _whiteRatio {
    final evaluation = _evaluation;

    if (evaluation == null) {
      return 0.5;
    }

    final mate = evaluation.mate;

    if (mate != null) {
      return mate > 0 ? 1 : 0;
    }

    final cp = evaluation.cp;

    if (cp == null) {
      return 0.5;
    }

    final normalized = cp.clamp(-_maxCp, _maxCp) / _maxCp;

    return ((normalized + 1) / 2).clamp(0.0, 1.0);
  }

  String get _label {
    final evaluation = _evaluation;

    if (evaluation == null) {
      return '0';
    }

    final mate = evaluation.mate;

    if (mate != null) {
      return 'M${mate.abs()}';
    }

    final cp = evaluation.cp;

    if (cp == null) {
      return '0';
    }

    final pawns = cp / 100;

    return pawns > 0
        ? '+${pawns.toStringAsFixed(1)}'
        : pawns.toStringAsFixed(1);
  }

  @override
  Widget build(BuildContext context) {
    final label = Text(
      _label,
      maxLines: 1,
      overflow: TextOverflow.clip,
      style: context.labelSmallTextStyle!.copyWith(
        color: context.appColors.primarySwatch,
        fontSize: 10,
      ),
    );

    if (_isHorizontal) {
      return SizedBox(
        width: _height,
        height: _width,
        child: Row(
          spacing: 6,
          children: [
            Expanded(
              child: ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: SizedBox(
                  height: 6,
                  child: ColoredBox(
                    color: Colors.grey.shade900,
                    child: Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: AnimatedFractionallySizedBox(
                        duration: const Duration(milliseconds: 250),
                        curve: Curves.easeOutCubic,
                        heightFactor: 1,
                        widthFactor: _whiteRatio,
                        child: ColoredBox(color: Colors.grey.shade300),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            label,
          ],
        ),
      );
    }

    return SizedBox(
      width: _width,
      height: _height,
      child: Column(
        children: [
          // The bar fills the space left above the label. The white share is a
          // fraction of the bar (never a pixel height), so it can't overflow
          // while the board — and thus this bar — animates its size on resize.
          Expanded(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_width / 2),
              child: ColoredBox(
                color: Colors.grey.shade900,
                child: Align(
                  alignment: Alignment.bottomCenter,
                  child: AnimatedFractionallySizedBox(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    widthFactor: 1,
                    heightFactor: _whiteRatio,
                    child: ColoredBox(color: Colors.grey.shade300),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 6),
          label,
        ],
      ),
    );
  }
}
