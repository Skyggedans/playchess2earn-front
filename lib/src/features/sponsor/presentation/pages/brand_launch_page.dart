import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/network/api/not_found.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/shell/integration/pages.dart';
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
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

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
                // The wizard draws a rail of its own while it is up, and this one
                // gives its keys to it.
                hasKeys: createdId.value != null || reached.value == .brand,
              ),
              const SizedBox(height: 24),
              brand.when(
                loading: () => const PfCardSpinner(),
                // A dead link is the not-found screen; a load that failed is
                // not "no such brand", and gets a way to try again.
                error: (error, _) => isNotFoundError(error)
                    ? const NotFoundPage()
                    : PfError(
                        t.preflight.brandFailed,
                        retryLabel: t.preflight.retry,
                        onRetry: () => ref.invalidate(brandProvider(slug)),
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

    // Watched, not read, and watched here rather than inside `go`: the draft is
    // an autoDispose provider, so presetting it through a bare `read` with
    // nothing listening throws the brand and its contribution away before the
    // wizard ever opens — and the launch quietly creates an unsponsored event.
    // Watching the notifier keeps it alive for as long as the pre-flight is on
    // screen without rebuilding on every keystroke inside the wizard.
    ref.watch(tournamentCreateControllerProvider.notifier);

    // A refresh that failed keeps the old value beside the error; bounds from
    // a budget the page could not confirm are no bounds.
    final data = budget.hasError ? null : budget.value;
    final billing = brand.billingMember;

    // Only a running campaign can take an event: a draft holds nothing, so a
    // boost booked against one would advertise a prize nobody is carrying.
    // Loading and failed are not "none": the list stays null until it is known.
    final campaignRows = ref.watch(brandCampaignsProvider(brand.slug));

    final campaigns = campaignRows.value
        ?.where((row) => row.takesEvents)
        .toList();

    final campaignId = useState<int?>(initialCampaignId);

    // A deep link or a list that moved since can name a campaign that is not on
    // offer. The id is kept as it came (the list may still be loading), but it
    // only counts, and only reaches the dropdown, when the list holds it.
    final chosen = campaigns
        ?.where((row) => row.id == campaignId.value)
        .firstOrNull;

    final isBilling =
        billing != null &&
        ref.watch(currentUserProvider).value?.id == billing.userId;

    final balance = isBilling
        ? ref.watch(walletBalanceProvider).value?.availableUsd
        : null;

    // What is wrong with the amount, judged against a budget that has loaded —
    // there are no bounds to fall back on while it has not.
    String? problem() {
      if (data == null) return null;

      final wanted = amount.value;

      if (wanted > 0 && wanted < data.minEventBoost) {
        return t.belowMin(min: formatSponsorMoney(data.minEventBoost));
      }

      if (wanted > data.maxEventBoost) {
        return t.aboveMax(max: formatSponsorMoney(data.maxEventBoost));
      }

      // The campaign's remaining budget is the second ceiling, and it gets its
      // own sentence: "more than the brand allows" and "more than this campaign
      // has left" are different problems with different fixes.
      if (chosen != null && wanted > chosen.remainingBudget) {
        return t.aboveCampaign(
          left: formatSponsorMoney(chosen.remainingBudget),
        );
      }

      // The escrow comes off the billing member's own balance, so only they
      // can be told they are short. Anyone else is judged by the server, which
      // knows a balance this screen was never shown.
      if (balance != null && wanted > balance) {
        return t.aboveBalance(balance: formatSponsorMoney(balance));
      }

      return null;
    }

    final message = problem();

    Future<void> go() async {
      // Judged again here rather than read from `message`: that is the value
      // of the last frame, and a tap can arrive before the keystroke before it
      // has been drawn.
      if (problem() != null) return;

      final wanted = amount.value;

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
          .setSponsorCampaign(chosen?.id);

      final created = await showTournamentCreateDialog(
        context,
        closesOnCreate: true,
        onStepChanged: (step) => onStep(LaunchStep.ofWizardStep(step)),
        // The page's rail is behind the wizard's barrier, where a click only
        // dismisses it; so the wizard draws the same rail, and a passed dot
        // goes back to its step, or closes the wizard for the first two.
        headerBuilder: (context, step, goTo, close) => LaunchStepper(
          current: LaunchStep.ofWizardStep(step),
          accent: brand.accent,
          onStepTap: (dot) {
            final target = dot.wizardStep;

            if (target == null) {
              close();
            } else {
              goTo(target);
            }
          },
        ),
      );

      // Backing out leaves the pre-flight standing, and the rail says so.
      if (created == null) {
        onStep(.brand);

        return;
      }

      onCreated(created);
    }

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
          if (budget.hasError) ...[
            const SizedBox(height: 10),
            PfError(
              t.budgetFailed,
              retryLabel: t.retry,
              onRetry: () => ref.invalidate(brandBudgetProvider(brand.slug)),
            ),
          ],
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
            child: MoneyInput(
              label: '',
              value: 0,
              isEnabled: data != null,
              errorText: message,
              onChanged: (value) => amount.value = value,
            ),
          ),
          const SizedBox(height: 6),
          Text(t.amountHint, style: AppText.captionFaint),
          const SizedBox(height: 18),
          if (campaigns == null && campaignRows.hasError)
            PfError(
              t.campaignsFailed,
              retryLabel: t.retry,
              onRetry: () => ref.invalidate(brandCampaignsProvider(brand.slug)),
            )
          else if (campaigns == null)
            const PfCardSpinner()
          else if (campaigns.isNotEmpty) ...[
            Text(t.campaign, style: AppText.fieldLabel),
            const SizedBox(height: 6),
            SizedBox(
              width: 320,
              child: DropdownButtonFormField<int?>(
                // Expanded so a long campaign name ellipsizes rather than
                // overflowing the field.
                isExpanded: true,
                initialValue: campaigns.any((row) => row.id == campaignId.value)
                    ? campaignId.value
                    : null,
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
          ] else
            Align(
              alignment: .centerLeft,
              child: GhostButton(
                onPressed: () =>
                    showCampaignEditDialog(context, slug: brand.slug),
                child: Text(t.startCampaign),
              ),
            ),
          const SizedBox(height: 18),
          Align(
            alignment: .centerLeft,
            child: GoldButton(
              onPressed: brand.canSpend && billing != null && data != null
                  ? go
                  : null,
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
