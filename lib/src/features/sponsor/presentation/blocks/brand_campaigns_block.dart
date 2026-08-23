import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/campaign_edit_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// The brand's campaigns, and the two decisions it can still take about each.
///
/// A draft costs nothing and is editable; launching it holds the platform's fee
/// and opens it for events. The four money figures are shown side by side
/// rather than netted, because a brand reconciles against what it promised,
/// what it has committed, what reached a winner and what came back — and one
/// number answers none of those.
class BrandCampaignsBlock extends HookConsumerWidget {
  const BrandCampaignsBlock({super.key, required this._brand});

  final Brand _brand;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns;
    final campaigns = ref.watch(brandCampaignsProvider(_brand.slug));
    final canSpend = _brand.myRole.canSpend;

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
              if (canSpend)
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
                ? Text(t.empty, style: AppText.captionFaint)
                : Column(
                    crossAxisAlignment: .stretch,
                    mainAxisSize: .min,
                    children: rows
                        .map(
                          (row) => _Row(
                            slug: _brand.slug,
                            campaign: row,
                            canSpend: canSpend,
                          ),
                        )
                        .toList(),
                  ),
          ),
        ],
      ),
    );
  }
}

class _Row extends HookConsumerWidget {
  const _Row({
    required this.slug,
    required this.campaign,
    required this.canSpend,
  });

  final String slug;
  final SponsorCampaign campaign;
  final bool canSpend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns;
    final isBusy = useState(false);
    final error = useState<String?>(null);

    Future<void> run(Future<SponsorCampaign> Function() action) async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await action();

        ref.invalidate(brandCampaignsProvider(slug));
      } catch (_) {
        error.value = t.actionFailed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;

    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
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
                  foreground: _tone(campaign.status),
                  child: Text(_label(context, campaign.status)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 22,
              runSpacing: 10,
              children: [
                _Figure(label: t.budget, amount: campaign.prizeBoostBudget),
                _Figure(label: t.committed, amount: campaign.committedBoost),
                _Figure(label: t.spent, amount: campaign.spentBoost),
                _Figure(label: t.refunded, amount: campaign.refundedBoost),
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
            if (message != null) ...[
              const SizedBox(height: 10),
              Text(
                message,
                style: AppText.caption.copyWith(color: Palette.red),
              ),
            ],
            if (canSpend && !campaign.status.isTerminal) ...[
              const SizedBox(height: 12),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  if (campaign.status.isEditable) ...[
                    GoldButton(
                      onPressed: isBusy.value
                          ? null
                          : () => run(
                              () => ref.read(launchCampaignUseCaseProvider)(
                                slug,
                                campaign.id,
                              ),
                            ),
                      child: Text(t.launch),
                    ),
                    GhostButton(
                      onPressed: isBusy.value
                          ? null
                          : () => showCampaignEditDialog(
                              context,
                              slug: slug,
                              campaign: campaign,
                            ),
                      child: Text(t.edit),
                    ),
                  ],
                  GhostButton(
                    onPressed: isBusy.value
                        ? null
                        : () => run(
                            () => ref.read(cancelCampaignUseCaseProvider)(
                              slug,
                              campaign.id,
                            ),
                          ),
                    child: Text(t.close),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  static Color _tone(SponsorCampaignStatus status) => switch (status) {
    .draft => Palette.inkDim,
    .live => Palette.green,
    .completed => Palette.yellow,
    .cancelled || .unknown => Palette.inkFaint,
  };

  static String _label(BuildContext context, SponsorCampaignStatus status) {
    final t = context.t.sponsor.brand.campaigns.status;

    return switch (status) {
      .draft => t.draft,
      .live => t.live,
      .completed => t.completed,
      .cancelled => t.cancelled,
      .unknown => t.unknown,
    };
  }
}

class _Figure extends StatelessWidget {
  const _Figure({required this.label, required this.amount});

  final String label;
  final double amount;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .start,
      mainAxisSize: .min,
      children: [
        CoinAmount(amount: formatSponsorMoney(amount), size: 13),
        const SizedBox(height: 2),
        Text(label.toUpperCase(), style: AppText.label),
      ],
    );
  }
}
