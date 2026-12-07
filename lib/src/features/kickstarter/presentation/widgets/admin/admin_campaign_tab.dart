import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/widgets/app_snack.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/kickstarter/application/kickstarter_providers.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/entities/kickstarter.dart';
import 'package:playchess2earn/src/features/kickstarter/domain/repositories/kickstarter_repository.dart';
import 'package:playchess2earn/src/features/kickstarter/presentation/kickstarter_format.dart';

/// The campaign's settings (EG-874, EG-875): its status — which decides where
/// every creator's link sends people — the URL, the totals typed in from
/// Kickstarter, and the creator pool's rules.
class AdminCampaignTab extends ConsumerWidget {
  const AdminCampaignTab({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campaign = ref.watch(adminKickstarterCampaignProvider);

    return switch (campaign) {
      AsyncData(:final value) => _CampaignForm(campaign: value),
      AsyncError() => PfError(
        context.t.kickstarter.admin.loadError,
        onRetry: () => ref.invalidate(adminKickstarterCampaignProvider),
      ),
      _ => const PfSpinner(),
    };
  }
}

class _CampaignForm extends HookConsumerWidget {
  const _CampaignForm({required this.campaign});

  final KickstarterCampaign campaign;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.kickstarter.admin;

    String dollars(int? cents) =>
        cents == null ? '' : (cents / 100).toStringAsFixed(2);

    final status = useState(campaign.status);
    final url = useTextEditingController(text: campaign.kickstarterUrl ?? '');
    final goal = useTextEditingController(text: dollars(campaign.goalCents));
    final pledged = useTextEditingController(
      text: dollars(campaign.pledgedCents),
    );
    final backers = useTextEditingController(
      text: campaign.backersCount?.toString() ?? '',
    );
    final collected = useTextEditingController(
      text: dollars(campaign.collectedCents),
    );
    final poolPercent = useTextEditingController(
      text: ((campaign.poolBasisPoints ?? 200) / 100).toString(),
    );
    final threshold = useTextEditingController(
      text: dollars(campaign.payoutThresholdCents ?? 0),
    );
    final excludeMinimumTier = useState(campaign.excludeMinimumTier ?? false);
    final showSubscriberCount = useState(campaign.showSubscriberCount ?? false);
    final subscriberThreshold = useTextEditingController(
      text: '${campaign.subscriberCountThreshold ?? 0}',
    );
    final isEmbedEnabled = useState(campaign.isEmbedEnabled ?? false);
    final isBusy = useState(false);

    Future<void> save() async {
      isBusy.value = true;

      try {
        await ref
            .read(manageKickstarterUseCaseProvider)
            .saveCampaign(
              KickstarterCampaign(
                status: status.value,
                kickstarterUrl: url.text.trim().isEmpty
                    ? null
                    : url.text.trim(),
                goalCents: centsFromDollars(goal.text),
                pledgedCents: centsFromDollars(pledged.text),
                backersCount: int.tryParse(backers.text.trim()),
                collectedCents: centsFromDollars(collected.text),
                poolBasisPoints:
                    ((double.tryParse(poolPercent.text.trim()) ?? 2) * 100)
                        .round(),
                payoutThresholdCents: centsFromDollars(threshold.text) ?? 0,
                excludeMinimumTier: excludeMinimumTier.value,
                showSubscriberCount: showSubscriberCount.value,
                subscriberCountThreshold:
                    int.tryParse(subscriberThreshold.text.trim()) ?? 0,
                isEmbedEnabled: isEmbedEnabled.value,
              ),
            );

        ref
          ..invalidate(adminKickstarterCampaignProvider)
          ..invalidate(adminKickstarterPoolProvider)
          ..invalidate(kickstarterCampaignProvider)
          ..invalidate(kickstarterLandingProvider);

        if (context.mounted) AppSnack.of(context).confirm(t.saved);
      } on KickstarterException catch (e) {
        if (context.mounted) AppSnack.of(context).error(e.message);
      } finally {
        if (context.mounted) isBusy.value = false;
      }
    }

    Widget field(String label, TextEditingController controller) => TextField(
      controller: controller,
      decoration: InputDecoration(labelText: label),
    );

    return SurfaceCard(
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: .stretch,
          spacing: 12,
          children: [
            DropdownButtonFormField<KickstarterCampaignStatus>(
              initialValue: status.value == .unknown
                  ? .prelaunch
                  : status.value,
              decoration: InputDecoration(labelText: t.status),
              items: [
                for (final value in KickstarterCampaignStatus.values.where(
                  (s) => s != .unknown,
                ))
                  DropdownMenuItem(
                    value: value,
                    child: Text(switch (value) {
                      .prelaunch => t.statuses.prelaunch,
                      .live => t.statuses.live,
                      .funded => t.statuses.funded,
                      .ended => t.statuses.ended,
                      .unknown => t.statuses.unknown,
                    }),
                  ),
              ],
              onChanged: (value) {
                if (value != null) status.value = value;
              },
            ),
            field(t.kickstarterUrl, url),
            field(t.goal, goal),
            field(t.pledged, pledged),
            field(t.backers, backers),
            field(t.collected, collected),
            field(t.poolPercent, poolPercent),
            field(t.threshold, threshold),
            ConsentCheckbox(
              label: t.excludeMinimumTier,
              isChecked: excludeMinimumTier.value,
              onChanged: (v) => excludeMinimumTier.value = v,
            ),
            ConsentCheckbox(
              label: t.showSubscriberCount,
              isChecked: showSubscriberCount.value,
              onChanged: (v) => showSubscriberCount.value = v,
            ),
            field(t.subscriberThreshold, subscriberThreshold),
            ConsentCheckbox(
              label: t.embedEnabled,
              isChecked: isEmbedEnabled.value,
              onChanged: (v) => isEmbedEnabled.value = v,
            ),
            Align(
              alignment: .centerLeft,
              child: GoldButton(
                isBusy: isBusy.value,
                onPressed: isBusy.value ? null : save,
                child: Text(t.save),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
