import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// Opens or edits a campaign. Returns the saved campaign, or null on dismiss.
///
/// One dialog for both because the two forms are the same two fields, and a
/// separate "edit" that drifted from "create" is how a budget ends up meaning
/// something different depending on which door it came through.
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

    final budget = useTextEditingController(
      text: existing == null
          ? ''
          // Plain digits: the field is parsed back on save, and a grouped
          // `20,000` would read as nothing.
          : formatCoinAmount(existing.prizeBoostBudget),
    );

    final missions = useTextEditingController(
      text: existing == null || existing.missionBudget <= 0
          ? ''
          : formatCoinAmount(existing.missionBudget),
    );

    final isBusy = useState(false);
    final error = useState<String?>(null);

    Future<void> submit() async {
      final typed = name.text.trim();
      final amount = double.tryParse(budget.text.trim()) ?? 0;
      final missionAmount = double.tryParse(missions.text.trim()) ?? 0;

      if (isBusy.value || typed.length < 2) return;

      isBusy.value = true;
      error.value = null;

      try {
        final saved = existing == null
            ? await ref.read(createCampaignUseCaseProvider)(
                slug,
                name: typed,
                prizeBoostBudget: amount,
                missionBudget: missionAmount,
              )
            : await ref.read(updateCampaignUseCaseProvider)(
                slug,
                existing.id,
                name: typed,
                prizeBoostBudget: amount,
                missionBudget: missionAmount,
              );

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
        child: Column(
          crossAxisAlignment: .stretch,
          mainAxisSize: .min,
          children: [
            TextField(
              controller: name,
              decoration: InputDecoration(labelText: t.name),
            ),
            const SizedBox(height: 14),
            TextField(
              controller: budget,
              keyboardType: .number,
              decoration: InputDecoration(labelText: t.budget),
            ),
            const SizedBox(height: 4),
            Text(t.budgetHint, style: AppText.captionFaint),
            const SizedBox(height: 14),
            TextField(
              controller: missions,
              keyboardType: .number,
              decoration: InputDecoration(labelText: t.missionBudget),
            ),
            const SizedBox(height: 4),
            Text(t.missionBudgetHint, style: AppText.captionFaint),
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
