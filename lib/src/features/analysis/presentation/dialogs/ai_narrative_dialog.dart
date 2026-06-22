import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_narrative.dart';

/// Modal showing the AI-written recap of a finished round. The recap is fetched
/// on open (generated server-side once, then cached), so it shows a spinner on
/// first view and resolves to prose — or a friendly error if unavailable.
class AiNarrativeDialog extends ConsumerWidget {
  const AiNarrativeDialog({
    super.key,
    required this.gameId,
    required this.round,
  });

  final String gameId;
  final int round;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.t.analysis;
    final lang = LocaleSettings.currentLocale.languageCode;
    final narrative = ref.watch(gameNarrativeProvider(gameId, round, lang));

    return Dialog(
      backgroundColor: Palette.navy2,
      shape: const RoundedRectangleBorder(borderRadius: AppRadii.brXl),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: .min,
            crossAxisAlignment: .start,
            children: [
              Row(
                spacing: 8,
                children: [
                  const Icon(
                    Icons.auto_awesome,
                    size: 18,
                    color: Palette.yellow,
                  ),
                  Text(l10n.aiAnalysisTitle, style: AppText.h2),
                ],
              ),
              const SizedBox(height: 18),
              ConstrainedBox(
                constraints: const BoxConstraints(maxHeight: 360),
                child: narrative.when(
                  loading: () => _Status(text: l10n.aiAnalysisLoading),
                  error: (_, _) => _Status(text: l10n.aiAnalysisError),
                  data: (data) =>
                      data.status == GameNarrativeStatus.ready &&
                          (data.text?.isNotEmpty ?? false)
                      ? SingleChildScrollView(
                          child: Text(
                            data.text!,
                            style: AppText.bodyDim.copyWith(fontSize: 14),
                          ),
                        )
                      : _Status(text: l10n.aiAnalysisError),
                ),
              ),
              const SizedBox(height: 18),
              Align(
                alignment: .centerRight,
                child: GhostButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: Text(l10n.aiAnalysisClose),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Centred status line for the loading / error states.
class _Status extends StatelessWidget {
  const _Status({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 24),
      child: Row(
        mainAxisAlignment: .center,
        spacing: 12,
        children: [
          const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(strokeWidth: 2),
          ),
          Flexible(
            child: Text(text, style: AppText.bodyDim.copyWith(fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
