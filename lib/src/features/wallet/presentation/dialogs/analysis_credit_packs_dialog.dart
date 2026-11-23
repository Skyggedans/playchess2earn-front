import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/analysis_credits_section.dart';

/// Opens the AI analysis credit packs over the current page (EG-807) — what
/// the analysis' unlock panel offers once the player has no credit left.
/// Completes when the dialog is closed, for the caller to read the credits
/// again.
Future<void> showAnalysisCreditPacks(BuildContext context) => showDialog<void>(
  context: context,
  builder: (dialogContext) => const AnalysisCreditPacksDialog(),
);

class AnalysisCreditPacksDialog extends StatelessWidget {
  const AnalysisCreditPacksDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              const AnalysisCreditsSection(),
              Align(
                alignment: .centerRight,
                child: TextButton(
                  // The builder's own context: the page's would resolve to
                  // the shell navigator and pop the page instead.
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(context.t.wallet.analysisCredits.close),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
