import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// The campaign, named and dated.
///
/// The dates are the two that cost money: when the fee was held, and when it
/// was settled. A draft says plainly that nothing is held yet — the difference
/// between a plan and a commitment is the whole point of the DRAFT state.
class CampaignHeaderBlock extends StatelessWidget {
  const CampaignHeaderBlock({super.key, required this._campaign});

  final SponsorCampaign _campaign;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns;
    final fundedAt = _campaign.fundedAt;
    final settledAt = _campaign.settledAt;

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Row(
          children: [
            Expanded(child: Text(_campaign.name, style: AppText.h3)),
            Pill(
              foreground: campaignStatusTone(_campaign.status),
              child: Text(campaignStatusLabel(context, _campaign.status)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Text(
          fundedAt == null
              ? t.detail.notFunded
              : t.detail.funded(at: formatMonthYear(fundedAt)),
          style: AppText.caption,
        ),
        if (settledAt != null) ...[
          const SizedBox(height: 4),
          Text(
            t.detail.settled(at: formatMonthYear(settledAt)),
            style: AppText.captionFaint,
          ),
        ],
        const SizedBox(height: 4),
        Text(
          '${t.detail.fee} · ${formatSponsorMoney(_campaign.feeAmount)}',
          style: AppText.captionFaint,
        ),
      ],
    );
  }
}
