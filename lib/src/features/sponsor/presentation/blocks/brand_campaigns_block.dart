import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/campaign_edit_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/campaign_figure.dart';

/// The brand's campaigns, as an index.
///
/// Summaries only, and every row opens the campaign's own screen. Launch and
/// Close used to live here; they moved to that screen, where the campaign's
/// events are on hand and a refusal can name the tournament holding it up
/// instead of saying "some event".
class BrandCampaignsBlock extends ConsumerWidget {
  const BrandCampaignsBlock({super.key, required this._brand});

  final Brand _brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns;
    final campaigns = ref.watch(brandCampaignsProvider(_brand.slug));

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.title, style: AppText.h2)),
              // Only a role that may commit the brand's money may write a plan
              // for spending it — the server refuses the rest, and offering the
              // button anyway would walk them into that refusal.
              if (_brand.myRole.canSpend)
                GhostButton(
                  onPressed: () =>
                      showCampaignEditDialog(context, slug: _brand.slug),
                  child: Text(t.newCampaign),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(t.subtitle, style: AppText.caption),
          const SizedBox(height: 14),
          campaigns.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Text(
              t.loadFailed,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
            data: (rows) => rows.isEmpty
                ? EmptyState.line(t.empty, padding: EdgeInsets.zero)
                : Column(
                    crossAxisAlignment: .stretch,
                    mainAxisSize: .min,
                    children: rows
                        .map((row) => _Row(slug: _brand.slug, campaign: row))
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.slug, required this.campaign});

  final String slug;
  final SponsorCampaign campaign;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: InkWell(
        borderRadius: AppRadii.brMd,
        onTap: () => BrandCampaignRoute(slug, '${campaign.id}').go(context),
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: Palette.navy2,
            border: Border.all(color: Palette.line),
            borderRadius: AppRadii.brMd,
          ),
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(campaign.name, style: AppText.captionStrong),
                  ),
                  Pill(
                    foreground: campaignStatusTone(campaign.status),
                    child: Text(campaignStatusLabel(context, campaign.status)),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 22,
                runSpacing: 10,
                children: [
                  CampaignFigure(
                    label: t.budget,
                    amount: campaign.prizeBoostBudget,
                  ),
                  CampaignFigure(
                    label: t.committed,
                    amount: campaign.committedBoost,
                  ),
                  CampaignFigure(label: t.spent, amount: campaign.spentBoost),
                  CampaignFigure(
                    label: t.refunded,
                    amount: campaign.refundedBoost,
                  ),
                ],
              ),
              if (campaign.status.takesEvents) ...[
                const SizedBox(height: 10),
                Text(
                  t.remaining(
                    amount: formatSponsorMoney(campaign.remainingBudget),
                  ),
                  style: AppText.captionFaint,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
