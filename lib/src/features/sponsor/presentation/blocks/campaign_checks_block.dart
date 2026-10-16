import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// The five gates a campaign passes, one row each, in gate order.
///
/// The server owns the rule and sends a verdict and a code; the client owns the
/// sentence. The list read carries no checks at all, so a campaign that came
/// from it draws nothing here rather than five rows of nothing. A gate or a
/// code this build does not know is left out: a guessed sentence is worse than
/// a missing row.
class CampaignChecksBlock extends StatelessWidget {
  const CampaignChecksBlock({super.key, required this._campaign});

  final SponsorCampaign _campaign;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.checks;

    final rows =
        _campaign.checks
            .where(
              (check) =>
                  checkGateLabel(context, check.gate) != null &&
                  checkSentence(context, check.code, _campaign.status) != null,
            )
            .toList()
          ..sort((a, b) => a.gate.compareTo(b.gate));

    if (rows.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: SurfaceCard(
        key: E2eKeys.campaignChecks,
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            Text(t.title, style: AppText.h3),
            const SizedBox(height: 12),
            for (final check in rows)
              _CheckRow(check: check, campaign: _campaign.status),
          ],
        ),
      ),
    );
  }
}

class _CheckRow extends StatelessWidget {
  const _CheckRow({required this._check, required this._campaign});

  final CampaignCheck _check;
  final SponsorCampaignStatus _campaign;

  @override
  Widget build(BuildContext context) {
    final tone = checkStatusTone(_check.status);

    return Padding(
      key: E2eKeys.campaignCheck(_check.gate),
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        crossAxisAlignment: .start,
        children: [
          Icon(
            switch (_check.status) {
              .pass => Icons.check_circle_outline_rounded,
              .warn => Icons.warning_amber_rounded,
              .block => Icons.block_rounded,
              .unknown => Icons.help_outline_rounded,
            },
            size: 20,
            color: tone,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: .start,
              mainAxisSize: .min,
              children: [
                Text(
                  checkGateLabel(context, _check.gate) ?? '',
                  style: AppText.captionStrong,
                ),
                const SizedBox(height: 2),
                Text(
                  checkSentence(context, _check.code, _campaign) ?? '',
                  style: AppText.caption,
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Pill(
            foreground: tone,
            child: Text(checkStatusLabel(context, _check.status)),
          ),
        ],
      ),
    );
  }
}
