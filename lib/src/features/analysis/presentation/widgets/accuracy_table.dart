import 'dart:math';

import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/analysis/presentation/analysis_inputs.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_card.dart';

/// The accuracy comparison: per-player accuracy %, a split bar, then the mistake
/// counts and average centipawn loss. Mirrors `AccuracyTable`.
class AccuracyTable extends StatelessWidget {
  const AccuracyTable({
    super.key,
    required this.result,
    required this.white,
    required this.black,
  });

  final AnalysisResultInfo result;
  final PlayerAccuracy white;
  final PlayerAccuracy black;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis;

    return AnalysisCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Column(
        crossAxisAlignment: .stretch,
        spacing: 12,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  result.whiteNickname ?? '—',
                  overflow: .ellipsis,
                  style: AppText.captionStrong,
                ),
              ),
              Text(l10n.accuracy, style: AppText.captionFaint),
              Expanded(
                child: Text(
                  result.blackNickname ?? '—',
                  overflow: .ellipsis,
                  textAlign: .end,
                  style: AppText.captionStrong,
                ),
              ),
            ],
          ),
          Row(
            children: [
              Text(
                '${white.accuracy.round()}%',
                style: AppText.display.copyWith(fontSize: 22),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: _AccuracyBar(
                    whiteAccuracy: white.accuracy,
                    blackAccuracy: black.accuracy,
                  ),
                ),
              ),
              Text(
                '${black.accuracy.round()}%',
                style: AppText.display.copyWith(fontSize: 22),
              ),
            ],
          ),
          _AccuracyRow(
            label: l10n.inaccuracies,
            white: white.inaccuracies,
            black: black.inaccuracies,
            color: Palette.yellow,
          ),
          _AccuracyRow(
            label: l10n.mistakes,
            white: white.mistakes,
            black: black.mistakes,
            color: Palette.redSoft,
          ),
          _AccuracyRow(
            label: l10n.blunders,
            white: white.blunders,
            black: black.blunders,
            color: Palette.red,
          ),
          _AccuracyRow(
            label: l10n.avgCentipawnLoss,
            white: white.acpl,
            black: black.acpl,
            color: Palette.inkFaint,
          ),
        ],
      ),
    );
  }
}

class _AccuracyBar extends StatelessWidget {
  const _AccuracyBar({
    required this.whiteAccuracy,
    required this.blackAccuracy,
  });

  final double whiteAccuracy;
  final double blackAccuracy;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(3),
      child: Row(
        children: [
          Expanded(
            flex: max(1, whiteAccuracy.round()),
            child: Container(height: 6, color: Palette.pieceWhite),
          ),
          const SizedBox(width: 2),
          Expanded(
            flex: max(1, blackAccuracy.round()),
            child: Container(height: 6, color: Palette.blue),
          ),
        ],
      ),
    );
  }
}

class _AccuracyRow extends StatelessWidget {
  const _AccuracyRow({
    required this.label,
    required this.white,
    required this.black,
    required this.color,
  });

  final String label;
  final int white;
  final int black;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        SizedBox(
          width: 36,
          child: Text(
            '$white',
            style: AppText.captionStrong.copyWith(
              color: white > black ? color : Palette.inkDim,
            ),
          ),
        ),
        Expanded(
          child: Row(
            mainAxisAlignment: .center,
            spacing: 6,
            children: [
              Container(
                width: 7,
                height: 7,
                decoration: BoxDecoration(color: color, shape: .circle),
              ),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: .ellipsis,
                  style: AppText.captionFaint,
                ),
              ),
            ],
          ),
        ),
        SizedBox(
          width: 36,
          child: Text(
            '$black',
            textAlign: .end,
            style: AppText.captionStrong.copyWith(
              color: black > white ? color : Palette.inkDim,
            ),
          ),
        ),
      ],
    );
  }
}
