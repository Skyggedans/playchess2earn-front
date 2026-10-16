import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';

/// The campaign, named and dated.
///
/// The dates are the two that cost money: when the fee was held, and when it
/// was settled. A draft says plainly that nothing is held yet — the difference
/// between a plan and a commitment is the whole point of the DRAFT state.
///
/// A campaign opened under a package also says which, and for how long: the
/// term is part of what was bought, and "Ends" appears once it has started.
class CampaignHeaderBlock extends ConsumerWidget {
  const CampaignHeaderBlock({super.key, required this._campaign});

  final SponsorCampaign _campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns;
    final fundedAt = _campaign.fundedAt;
    final settledAt = _campaign.settledAt;
    final endsAt = _campaign.endsAt;

    final package = packageById(
      ref.watch(sponsorPackagesProvider).value,
      _campaign.packageId,
    );

    final days = package?.periodDays;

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
        if (package != null || endsAt != null) ...[
          const SizedBox(height: 4),
          Column(
            key: E2eKeys.campaignTerm,
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              if (package != null)
                Text(
                  days == null
                      ? package.name
                      : t.detail.packageTerm(name: package.name, days: days),
                  style: AppText.caption,
                ),
              if (endsAt != null)
                Text(
                  t.detail.ends(date: formatEventDate(endsAt, DateTime.now())),
                  style: AppText.captionFaint,
                ),
            ],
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
