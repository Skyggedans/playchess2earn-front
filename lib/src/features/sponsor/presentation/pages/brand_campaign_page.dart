import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/campaign_actions_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/campaign_budget_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/campaign_events_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/campaign_header_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/campaign_missions_block.dart';

/// One campaign: what it promised, what it spent, and on what.
///
/// The list in the cabinet can only show aggregates. This is where the four
/// money columns stop being four numbers and become a bar and a list of the
/// tournaments they were spent on.
class BrandCampaignPage extends ConsumerWidget {
  const BrandCampaignPage({
    super.key,
    required this.slug,
    required this.campaignId,
  });

  final String slug;
  final int campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaign = ref.watch(brandCampaignProvider(slug, campaignId));

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                28,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: campaign.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Text(
                  context.t.sponsor.page.notFoundTitle,
                  style: AppText.h3,
                ),
                data: (data) => _Body(slug: slug, campaign: data),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Body extends ConsumerWidget {
  const _Body({required this.slug, required this.campaign});

  final String slug;
  final SponsorCampaign campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // The brand answers one question here — may this person spend — and a
    // brand that has not loaded yet answers no, which hides the buttons rather
    // than offering ones the server would refuse.
    final canSpend =
        ref.watch(brandProvider(slug)).value?.myRole.canSpend ?? false;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        CampaignHeaderBlock(campaign: campaign),
        const SizedBox(height: 18),
        CampaignActionsBlock(
          slug: slug,
          campaign: campaign,
          canSpend: canSpend,
        ),
        const SizedBox(height: 20),
        CampaignBudgetBlock(campaign: campaign),
        const SizedBox(height: 20),
        CampaignMissionsBlock(
          slug: slug,
          campaign: campaign,
          canSpend: canSpend,
        ),
        const SizedBox(height: 20),
        CampaignEventsBlock(campaign: campaign),
      ],
    );
  }
}
