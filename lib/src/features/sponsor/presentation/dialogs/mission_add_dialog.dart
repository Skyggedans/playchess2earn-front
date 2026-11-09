import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/cents_input_formatter.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/mission_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/mission_ban_list.dart';

/// Buys a mission for a draft campaign.
///
/// The template list comes from the server, not from a constant here: the
/// catalog is closed on that side and carries whether each entry's signal
/// actually exists in this deployment. A brand must not be able to buy a
/// mission that can never complete, and the client is the wrong place to know
/// which those are.
Future<SponsorMission?> showMissionAddDialog(
  BuildContext context, {
  required String slug,
  required int campaignId,
  required List<SponsorCampaignEvent> events,
}) => showDialog<SponsorMission>(
  context: context,
  builder: (_) =>
      _MissionAddDialog(slug: slug, campaignId: campaignId, events: events),
);

class _MissionAddDialog extends HookConsumerWidget {
  const _MissionAddDialog({
    required this.slug,
    required this.campaignId,
    required this.events,
  });

  final String slug;
  final int campaignId;
  final List<SponsorCampaignEvent> events;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns.missions;
    final catalog = ref.watch(missionTemplatesProvider).value ?? const [];
    final offered = catalog.where((option) => option.isAvailable).toList();

    final chosen = useState<MissionTemplateOption?>(null);
    final reward = useTextEditingController();
    final budget = useTextEditingController();
    final threshold = useTextEditingController();
    final codes = useTextEditingController();
    final tournamentId = useState<String?>(events.firstOrNull?.tournamentId);
    final isBusy = useState(false);
    final error = useState<String?>(null);

    final option = chosen.value ?? offered.firstOrNull;

    // An event-scoped mission needs an event. A campaign with none cannot take
    // one yet, and the server would refuse it — so say that here rather than
    // letting somebody fill the form in and be told at the end.
    final needsEvent = (option?.isEventScoped ?? false) && events.isEmpty;

    // A code mission buys a pool, not a budget: it never touches escrow, so the
    // form asks for the brand's own codes instead of an amount.
    final paysCode = option?.paysCode ?? false;

    List<String> typedCodes() => codes.text
        .split(RegExp(r'[\r\n,]+'))
        .map((code) => code.trim())
        .where((code) => code.isNotEmpty)
        .toList();

    Future<void> submit() async {
      final template = option;

      if (isBusy.value || template == null) return;

      final pool = paysCode ? typedCodes() : const <String>[];

      if (paysCode && pool.isEmpty) {
        error.value = t.codesRequired;

        return;
      }

      isBusy.value = true;
      error.value = null;

      try {
        final created = await ref
            .read(sponsorRepositoryProvider)
            .createMission(
              slug,
              campaignId,
              template: template.template,
              tournamentId: template.isEventScoped ? tournamentId.value : null,
              rewardAmount: paysCode
                  ? 0
                  : double.tryParse(reward.text.trim()) ?? 0,
              totalBudget: paysCode
                  ? 0
                  : double.tryParse(budget.text.trim()) ?? 0,
              promoCodes: pool,
              threshold: template.isThresholdSettable
                  ? int.tryParse(threshold.text.trim()) ??
                        template.defaultThreshold
                  : template.defaultThreshold,
            );

        ref.invalidate(campaignMissionsProvider(slug, campaignId));
        ref.invalidate(brandCampaignProvider(slug, campaignId));

        if (context.mounted) Navigator.of(context).pop(created);
      } catch (cause) {
        // A campaign holding a youth event pays no money, and the server names
        // that; any other refusal shows the server's own sentence, and only a
        // failure with none keeps the generic one.
        error.value = apiErrorCodeOf(cause) == 'SPONSOR_YOUTH_MONEY_MISSION'
            ? t.youthEvent
            : apiErrorMessageOf(cause) ?? t.saveFailed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;

    return AlertDialog(
      title: Text(t.newTitle),
      content: SizedBox(
        width: 440,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              DropdownButtonFormField<MissionTemplateKind>(
                // Expanded so a long template name ellipsizes instead of
                // overflowing the dialog's fixed width.
                isExpanded: true,
                initialValue: option?.template,
                decoration: InputDecoration(labelText: t.template),
                items: [
                  for (final entry in offered)
                    DropdownMenuItem(
                      value: entry.template,
                      child: Text(
                        missionTitle(
                          context,
                          entry.template,
                          threshold: entry.defaultThreshold,
                        ),
                        overflow: .ellipsis,
                      ),
                    ),
                ],
                onChanged: (value) => chosen.value = offered
                    .where((entry) => entry.template == value)
                    .firstOrNull,
              ),
              if (needsEvent) ...[
                const SizedBox(height: 14),
                Text(
                  t.needsEvent,
                  style: AppText.caption.copyWith(color: Palette.caution),
                ),
              ] else if (option?.isEventScoped ?? false) ...[
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  isExpanded: true,
                  initialValue: tournamentId.value,
                  decoration: InputDecoration(labelText: t.eventOnly),
                  items: [
                    for (final event in events)
                      DropdownMenuItem(
                        value: event.tournamentId,
                        child: Text(
                          event.tournament?.name ?? event.tournamentId,
                          overflow: .ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => tournamentId.value = value,
                ),
              ],
              if (option?.isThresholdSettable ?? false) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: threshold,
                  keyboardType: .number,
                  decoration: InputDecoration(labelText: t.target),
                ),
              ],
              if (paysCode) ...[
                const SizedBox(height: 14),
                TextField(
                  controller: codes,
                  minLines: 3,
                  maxLines: 5,
                  decoration: InputDecoration(labelText: t.codes),
                ),
                const SizedBox(height: 4),
                Text(t.codesHint, style: AppText.captionFaint),
              ] else ...[
                const SizedBox(height: 14),
                TextField(
                  controller: reward,
                  keyboardType: const .numberWithOptions(decimal: true),
                  inputFormatters: const [CentsInputFormatter()],
                  decoration: InputDecoration(labelText: t.reward),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: budget,
                  keyboardType: const .numberWithOptions(decimal: true),
                  inputFormatters: const [CentsInputFormatter()],
                  decoration: InputDecoration(labelText: t.budget),
                ),
              ],
              if (option?.needsReview ?? false) ...[
                const SizedBox(height: 12),
                Text(
                  t.needsReview,
                  style: AppText.caption.copyWith(color: Palette.caution),
                ),
              ],
              const SizedBox(height: 12),
              const MissionBanList(),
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
          onPressed: isBusy.value || option == null || needsEvent
              ? null
              : submit,
          child: Text(t.save),
        ),
      ],
    );
  }
}
