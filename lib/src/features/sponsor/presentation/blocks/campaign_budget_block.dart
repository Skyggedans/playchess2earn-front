import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/campaign_budget_bar.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/campaign_figure.dart';

/// Where the campaign's budget stands.
///
/// The bar and the figures say the same thing twice on purpose: the bar makes
/// the proportions obvious at a glance, the numbers are what a brand
/// reconciles against.
class CampaignBudgetBlock extends StatelessWidget {
  const CampaignBudgetBlock({super.key, required this._campaign});

  final SponsorCampaign _campaign;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.detail.budgetTitle, style: AppText.h2),
          const SizedBox(height: 14),
          CampaignBudgetBar(
            budget: _campaign.prizeBoostBudget,
            committed: _campaign.committedBoost,
            spent: _campaign.spentBoost,
            refunded: _campaign.refundedBoost,
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 26,
            runSpacing: 12,
            children: [
              CampaignFigure(
                label: t.budget,
                amount: _campaign.prizeBoostBudget,
              ),
              CampaignFigure(
                label: t.committed,
                amount: _campaign.committedBoost,
                tone: Palette.yellow,
              ),
              CampaignFigure(
                label: t.spent,
                amount: _campaign.spentBoost,
                tone: Palette.green,
              ),
              CampaignFigure(
                label: t.refunded,
                amount: _campaign.refundedBoost,
              ),
              CampaignFigure(
                label: t.detail.uncommitted,
                amount: _campaign.remainingBudget,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
