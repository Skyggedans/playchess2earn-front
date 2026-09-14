import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/blocks/brand_visibility_map_block.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/campaign_edit_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/brand_logo.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/launch_stepper.dart';
import 'package:playchess2earn/src/features/tournaments/integration/blocks.dart';
import 'package:playchess2earn/src/features/tournaments/integration/controllers.dart';
import 'package:playchess2earn/src/features/tournaments/integration/dialogs.dart';

/// Launching a sponsored tournament, brand-first.
///
/// The design draws seven steps. Five of them are the ordinary create wizard,
/// and the other two are states around it — the storyboard opens on the lobby
/// and closes on the live row. So this page owns the first and the last, and
/// hands the middle to the wizard with the brand already attached — following
/// it from behind the modal so the rail up here moves with the one inside.
/// Inventing two extra wizard steps to match the drawing would have been the
/// wrong way to make the picture true.
class BrandLaunchPage extends HookConsumerWidget {
  const BrandLaunchPage({super.key, required this.slug, this.campaignId});

  final String slug;

  /// Preselected when the organizer arrived from a campaign's own screen.
  final int? campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.launch;
    final brand = ref.watch(brandProvider(slug));
    final createdId = useState<String?>(null);

    // Where the wizard is, relayed from behind the modal so the rail keeps up;
    // back on the brand when the organizer backs out.
    final reached = useState(LaunchStep.brand);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          top: 28,
          maxWidth: 900,
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              Text(t.title, style: AppText.h3),
              const SizedBox(height: 8),
              Text(t.subtitle, style: AppText.caption),
              const SizedBox(height: 20),
              LaunchStepper(
                current: createdId.value == null ? reached.value : .live,
                accent: brand.value?.accent,
              ),
              const SizedBox(height: 24),
              brand.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Text(
                  context.t.sponsor.page.notFoundTitle,
                  style: AppText.h3,
                ),
                data: (data) => createdId.value == null
                    ? _Preflight(
                        brand: data,
                        initialCampaignId: campaignId,
                        onStep: (step) => reached.value = step,
                        onCreated: (id) => createdId.value = id,
                      )
                    : _Live(brand: data, tournamentId: createdId.value!),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Preflight extends HookConsumerWidget {
  const _Preflight({
    required this.brand,
    required this.onStep,
    required this.onCreated,
    this.initialCampaignId,
  });

  final Brand brand;

  /// Seeds the picker when the flow was entered from a campaign's own screen.
  final int? initialCampaignId;

  /// Told where the wizard is, so the page can light the step behind the
  /// modal — and `.brand` again when the organizer backs out of it.
  final ValueChanged<LaunchStep> onStep;

  /// Handed the new tournament's id so the page can light its last step.
  final ValueChanged<String> onCreated;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.launch.preflight;
    final budget = ref.watch(brandBudgetProvider(brand.slug));
    final amount = useState<double>(0);
    final error = useState<String?>(null);

    // Watched, not read, and watched here rather than inside `go`: the draft is
    // an autoDispose provider, so presetting it through a bare `read` with
    // nothing listening throws the brand and its contribution away before the
    // wizard ever opens — and the launch quietly creates an unsponsored event.
    // Watching the notifier keeps it alive for as long as the pre-flight is on
    // screen without rebuilding on every keystroke inside the wizard.
    ref.watch(tournamentCreateControllerProvider.notifier);

    final data = budget.value;
    final billing = brand.billingMember;

    // Only a running campaign can take an event: a draft holds nothing, so a
    // boost booked against one would advertise a prize nobody is carrying.
    final campaigns =
        (ref.watch(brandCampaignsProvider(brand.slug)).value ??
                const <SponsorCampaign>[])
            .where((row) => row.status.takesEvents)
            .toList();

    final campaignId = useState<int?>(initialCampaignId);

    final chosen = campaigns
        .where((row) => row.id == campaignId.value)
        .firstOrNull;

    Future<void> go() async {
      final min = data?.minEventBoost ?? 0;
      final max = data?.maxEventBoost ?? double.infinity;
      final wanted = amount.value;

      if (wanted > 0 && wanted < min) {
        error.value = t.belowMin(min: formatSponsorMoney(min));

        return;
      }

      if (wanted > max) {
        error.value = t.aboveMax(
          brand: brand.name,
          max: formatSponsorMoney(max),
        );

        return;
      }

      // The campaign's remaining budget is the second ceiling, and it gets its
      // own sentence: "more than the brand allows" and "more than this campaign
      // has left" are different problems with different fixes.
      if (chosen != null && wanted > chosen.remainingBudget) {
        error.value = t.aboveCampaign(
          campaign: chosen.name,
          remaining: formatSponsorMoney(chosen.remainingBudget),
        );

        return;
      }

      error.value = null;

      // Attach the brand before the wizard opens rather than making the
      // organizer pick it again on step three — they arrived here from the
      // brand's own page, so the answer is already known.
      ref
          .read(tournamentCreateControllerProvider.notifier)
          .selectSponsorBrand(
            sponsorId: brand.id,
            name: brand.name,
            logoUrl: brand.logoUrl,
            accent: brand.accent,
          );

      ref
          .read(tournamentCreateControllerProvider.notifier)
          .setSponsorAmount(wanted);

      ref
          .read(tournamentCreateControllerProvider.notifier)
          .setSponsorCampaign(campaignId.value);

      final created = await showTournamentCreateDialog(
        context,
        closesOnCreate: true,
        onStepChanged: (step) => onStep(LaunchStep.ofWizardStep(step)),
      );

      // Backing out leaves the pre-flight standing, and the rail says so.
      if (created == null) {
        onStep(.brand);

        return;
      }

      onCreated(created);
    }

    final message = error.value;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              BrandLogo(
                name: brand.name,
                logoUrl: brand.logoUrl,
                accent: brand.accent,
                size: 48,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Text(t.title(brand: brand.name), style: AppText.h2),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            billing == null
                ? t.budgetNobody
                : t.budgetHeld(nickname: billing.nickname),
            style: AppText.caption,
          ),
          if (data != null && !data.isMoneyEnabled) ...[
            const SizedBox(height: 10),
            Text(
              t.moneyOff,
              style: AppText.caption.copyWith(color: Palette.caution),
            ),
          ],
          if (!brand.canSpend) ...[
            const SizedBox(height: 10),
            Text(
              t.cannotSpend(brand: brand.name),
              style: AppText.caption.copyWith(color: Palette.red),
            ),
          ],
          const SizedBox(height: 18),
          Text(t.amount, style: AppText.fieldLabel),
          const SizedBox(height: 6),
          SizedBox(
            width: 200,
            child: TextFormField(
              keyboardType: .number,
              onChanged: (raw) => amount.value = double.tryParse(raw) ?? 0,
            ),
          ),
          const SizedBox(height: 6),
          Text(t.amountHint, style: AppText.captionFaint),
          if (campaigns.isNotEmpty) ...[
            const SizedBox(height: 18),
            Text(t.campaign, style: AppText.fieldLabel),
            const SizedBox(height: 6),
            SizedBox(
              width: 320,
              child: DropdownButtonFormField<int?>(
                // Expanded so a long campaign name ellipsizes rather than
                // overflowing the field.
                isExpanded: true,
                initialValue: campaignId.value,
                items: [
                  DropdownMenuItem(value: null, child: Text(t.noCampaign)),
                  for (final row in campaigns)
                    DropdownMenuItem(
                      value: row.id,
                      child: Text(
                        t.campaignOption(
                          name: row.name,
                          remaining: formatSponsorMoney(row.remainingBudget),
                        ),
                        overflow: .ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => campaignId.value = value,
              ),
            ),
            const SizedBox(height: 6),
            Text(t.campaignHint, style: AppText.captionFaint),
          ] else ...[
            const SizedBox(height: 18),
            Align(
              alignment: .centerLeft,
              child: GhostButton(
                onPressed: () =>
                    showCampaignEditDialog(context, slug: brand.slug),
                child: Text(t.startCampaign),
              ),
            ),
          ],
          if (message != null) ...[
            const SizedBox(height: 10),
            Text(message, style: AppText.caption.copyWith(color: Palette.red)),
          ],
          const SizedBox(height: 18),
          Align(
            alignment: .centerLeft,
            child: GoldButton(
              onPressed: brand.canSpend && billing != null ? go : null,
              child: Text(t.continueLabel),
            ),
          ),
          const SizedBox(height: 26),
          BrandVisibilityMap(brand: brand),
        ],
      ),
    );
  }
}

class _Live extends StatelessWidget {
  const _Live({required this.brand, required this.tournamentId});

  final Brand brand;
  final String tournamentId;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.launch.live;

    return SurfaceCard(
      padding: const EdgeInsets.all(20),
      color: Palette.navy2,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.title, style: AppText.h2),
          const SizedBox(height: 8),
          Text(t.body(brand: brand.name), style: AppText.caption),
          const SizedBox(height: 16),
          // The storyboard's seventh frame: the event drawn the way the lobby
          // draws it, so the organizer sees what their players will.
          TournamentLiveRowBlock(tournamentId: tournamentId),
          const SizedBox(height: 16),
          Align(
            alignment: .centerLeft,
            child: GoldButton(
              onPressed: () => TournamentRoute(tournamentId).go(context),
              child: Text(t.openTournament),
            ),
          ),
          const SizedBox(height: 26),
          BrandVisibilityMap(brand: brand, tournamentId: tournamentId),
        ],
      ),
    );
  }
}
