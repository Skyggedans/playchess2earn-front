import 'dart:math';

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
  });

  final PositionEvaluation? _evaluation;
  final double _height;
  final double _width;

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
    final whiteHeight = max(0.0, _height * _whiteRatio);
    final blackHeight = max(0.0, _height - whiteHeight);

    return SizedBox(
      width: _width,
      height: _height,
      child: Column(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(_width / 2),
            child: SizedBox(
              width: _width,
              height: _height - 22,
              child: Column(
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    width: _width,
                    height: blackHeight * ((_height - 22) / _height),
                    color: Colors.grey.shade900,
                  ),
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOutCubic,
                    width: _width,
                    height: whiteHeight * ((_height - 22) / _height),
                    color: Colors.grey.shade300,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _label,
            maxLines: 1,
            overflow: TextOverflow.clip,
            style: context.labelSmallTextStyle!.copyWith(
              color: context.appColors.primarySwatch,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }
}
