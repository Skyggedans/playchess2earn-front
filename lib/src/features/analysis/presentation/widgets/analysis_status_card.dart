import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/presentation/widgets/analysis_card.dart';

/// Stand-in for the engine panels while the deeper pass runs ([isFailed] false)
/// or when it couldn't be produced ([isFailed] true).
class AnalysisStatusCard extends StatelessWidget {
  const AnalysisStatusCard({super.key, required this.isFailed});

  final bool isFailed;

  @override
  Widget build(BuildContext context) {
    final l10n = context.t.analysis;

    return AnalysisCard(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: Column(
        spacing: 12,
        children: [
          if (isFailed)
            const Icon(Icons.error_outline, size: 28, color: Palette.inkFaint)
          else
            const SizedBox(
              width: 26,
              height: 26,
              child: CircularProgressIndicator(
                strokeWidth: 2.5,
                color: Palette.yellow,
              ),
            ),
          Text(
            isFailed ? l10n.unavailable : l10n.analyzing,
            textAlign: .center,
            style: AppText.bodyStrong,
          ),
          Text(
            isFailed ? l10n.unavailableSubtitle : l10n.analyzingSubtitle,
            textAlign: .center,
            style: AppText.captionFaint.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }
}
