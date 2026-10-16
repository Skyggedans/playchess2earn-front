import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// Opens or edits a campaign. Returns the saved campaign, or null on dismiss.
///
/// One dialog for both because the two forms are the same two fields, and a
/// separate "edit" that drifted from "create" is how a budget ends up meaning
/// something different depending on which door it came through.
///
/// [package] is the package chosen on /sponsors. It is sent on create and
/// never on an edit — the package is fixed when the campaign is opened, and
/// the server's update body does not know the property. An edit still shows
/// the package its campaign was opened under.
Future<SponsorCampaign?> showCampaignEditDialog(
  BuildContext context, {
  required String slug,
  SponsorCampaign? campaign,
  String? package,
}) => showDialog<SponsorCampaign>(
  context: context,
  builder: (_) =>
      _CampaignEditDialog(slug: slug, campaign: campaign, package: package),
);

class _CampaignEditDialog extends HookConsumerWidget {
  const _CampaignEditDialog({required this.slug, this.campaign, this.package});

  final String slug;
  final SponsorCampaign? campaign;
  final String? package;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns;
    final existing = campaign;

    final name = useTextEditingController(text: existing?.name ?? '');
    final budget = useState(existing?.prizeBoostBudget ?? 0);
    final missions = useState(existing?.missionBudget ?? 0);
    final isBusy = useState(false);
    final error = useState<String?>(null);

    // The list is the server's present word on the tier; until it arrives, or
    // if it no longer carries the id, there is simply nothing to say about it.
    final tier = packageById(
      ref.watch(sponsorPackagesProvider).value,
      existing?.packageId ?? package,
    );

    final minimum = tier?.minBudget;

    Future<void> submit() async {
      final typed = name.text.trim();

      if (isBusy.value || typed.length < 2) return;

      isBusy.value = true;
      error.value = null;

      try {
        final saved = existing == null
            ? await ref.read(createCampaignUseCaseProvider)(
                slug,
                name: typed,
                prizeBoostBudget: budget.value,
                missionBudget: missions.value,
                packageId: package,
              )
            : await ref.read(updateCampaignUseCaseProvider)(
                slug,
                existing.id,
                name: typed,
                prizeBoostBudget: budget.value,
                missionBudget: missions.value,
              );

        // The page watches the one-campaign read, not the list: without this
        // the blockers it shows would stay those of the budget before the save.
        // Only a page that is open has one to update.
        if (existing != null &&
            ref.exists(brandCampaignProvider(slug, existing.id))) {
          ref
              .read(brandCampaignProvider(slug, existing.id).notifier)
              .replace(saved);
        }

        ref.invalidate(brandCampaignsProvider(slug));

        if (context.mounted) Navigator.of(context).pop(saved);
      } catch (_) {
        error.value = t.saveFailed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;

    return AlertDialog(
      title: Text(existing == null ? t.newTitle : t.editTitle),
      content: SizedBox(
        width: 420,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              if (tier != null) ...[
                Align(
                  alignment: .centerLeft,
                  child: _PackageChip(tier: tier),
                ),
                const SizedBox(height: 14),
              ],
              TextField(
                controller: name,
                decoration: InputDecoration(labelText: t.name),
              ),
              const SizedBox(height: 14),
              MoneyInput(
                label: t.budget,
                value: budget.value,
                onChanged: (amount) => budget.value = amount,
              ),
              const SizedBox(height: 4),
              Text(t.budgetHint, style: AppText.captionFaint),
              const SizedBox(height: 14),
              MoneyInput(
                label: t.missionBudget,
                value: missions.value,
                onChanged: (amount) => missions.value = amount,
              ),
              const SizedBox(height: 4),
              Text(t.missionBudgetHint, style: AppText.captionFaint),
              // Judged as it is typed, but only said, never enforced: a draft
              // costs nothing, and the launch is what holds the floor.
              if (tier != null &&
                  minimum != null &&
                  budget.value + missions.value < minimum) ...[
                const SizedBox(height: 12),
                Text(
                  t.belowMinimum(
                    name: tier.name,
                    min: formatSponsorMoney(minimum),
                  ),
                  style: AppText.caption.copyWith(color: Palette.caution),
                ),
              ],
              if (message != null) ...[
                const SizedBox(height: 12),
                Text(
                  message,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
              ],
            ],
          ),
        ),
      ),
      actions: [
        GhostButton(
          // The dialog lands on the root navigator, so this pops the builder's
          // context — popping the page's would take the page with it.
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        GoldButton(
          onPressed: isBusy.value ? null : submit,
          child: Text(t.save),
        ),
      ],
    );
  }
}

/// The package the campaign is opened under: its name, its floor and, when it
/// has one, its term.
class _PackageChip extends StatelessWidget {
  const _PackageChip({required this.tier});

  final SponsorPackage tier;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns;
    final minimum = tier.minBudget;
    final term = tier.periodDays;

    final label = switch ((minimum, term)) {
      (null, _) => tier.name,
      (final min?, null) => t.packageChip(
        name: tier.name,
        min: formatSponsorMoney(min),
      ),
      (final min?, final days?) => t.packageChipTerm(
        name: tier.name,
        min: formatSponsorMoney(min),
        days: days,
      ),
    };

    return Pill(key: E2eKeys.campaignPackageChip, child: Text(label));
  }
}
