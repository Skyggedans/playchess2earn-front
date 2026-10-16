import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/mission_add_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/quiz_edit_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/mission_labels.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/mission_claims_bar.dart';

/// What players can earn from this campaign.
///
/// Composable while the campaign is a draft and read-only after: a live
/// campaign has already had its mission budget escrowed, and adding to it
/// afterwards would advertise money nobody is holding.
class CampaignMissionsBlock extends HookConsumerWidget {
  const CampaignMissionsBlock({
    super.key,
    required this._slug,
    required this._campaign,
    required this._canSpend,
  });

  final String _slug;
  final SponsorCampaign _campaign;
  final bool _canSpend;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns.missions;
    final missions = ref.watch(campaignMissionsProvider(_slug, _campaign.id));
    final isEditable = _campaign.status.isEditable && _canSpend;
    final hasBudget = _campaign.missionBudget > 0;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(child: Text(t.title, style: AppText.h2)),
              if (isEditable && hasBudget)
                GhostButton(
                  onPressed: () => showMissionAddDialog(
                    context,
                    slug: _slug,
                    campaignId: _campaign.id,
                    events: _campaign.events,
                  ),
                  child: Text(t.add),
                ),
            ],
          ),
          const SizedBox(height: 6),
          Text(t.subtitle, style: AppText.caption),
          if (isEditable && !hasBudget) ...[
            const SizedBox(height: 10),
            Text(
              t.noBudget,
              style: AppText.caption.copyWith(color: Palette.caution),
            ),
          ],
          if (hasBudget) ...[
            const SizedBox(height: 10),
            Text(
              t.budgetLeft(
                amount: formatSponsorMoney(
                  _campaign.missionBudget - _campaign.committedMissions,
                ),
              ),
              style: AppText.captionFaint,
            ),
          ],
          const SizedBox(height: 14),
          missions.when(
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => Text(
              t.loadFailed,
              style: AppText.caption.copyWith(color: Palette.red),
            ),
            data: (rows) => rows.isEmpty
                ? EmptyState.line(
                    _campaign.status.isEditable ? t.empty : t.emptyLive,
                    padding: EdgeInsets.zero,
                  )
                : Column(
                    crossAxisAlignment: .stretch,
                    mainAxisSize: .min,
                    children: rows
                        .map(
                          (row) => _Row(
                            slug: _slug,
                            campaignId: _campaign.id,
                            mission: row,
                            isEditable: isEditable,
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
    required this.campaignId,
    required this.mission,
    required this.isEditable,
  });

  final String slug;
  final int campaignId;
  final SponsorMission mission;
  final bool isEditable;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns.missions;
    final isBusy = useState(false);
    final error = useState<String?>(null);

    Future<void> remove() async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref
            .read(sponsorRepositoryProvider)
            .deleteMission(slug, campaignId, mission.id);

        ref.invalidate(campaignMissionsProvider(slug, campaignId));
        ref.invalidate(brandCampaignProvider(slug, campaignId));
      } catch (_) {
        error.value = t.removeFailed;
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;
    final quizStatus = mission.quizStatus;
    final quizChip = quizStatus == null
        ? null
        : quizChipLabel(context, quizStatus);

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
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
                  child: Text(
                    missionTitle(
                      context,
                      mission.template,
                      threshold: mission.threshold,
                    ),
                    style: AppText.captionStrong,
                  ),
                ),
                if (quizChip != null && quizStatus != null) ...[
                  Pill(
                    key: E2eKeys.missionQuizStatus(mission.id),
                    foreground: quizStatusTone(quizStatus),
                    child: Text(quizChip),
                  ),
                  const SizedBox(width: 8),
                ],
                Pill(
                  foreground: missionStatusTone(mission.status),
                  child: Text(missionStatusLabel(context, mission.status)),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 14,
              runSpacing: 6,
              children: [
                Text(
                  '${t.reward} · ${formatSponsorMoney(mission.rewardAmount)}',
                  style: AppText.captionFaint,
                ),
                Text(
                  '${t.fund} · ${formatSponsorMoney(mission.totalBudget)}',
                  style: AppText.captionFaint,
                ),
                Text(
                  mission.capPerDay == null ? t.eachPlayer : t.eachDay,
                  style: AppText.captionFaint,
                ),
                Text(
                  t.floor(
                    reputation: mission.minReputation,
                    days: mission.minAccountAgeDays,
                  ),
                  style: AppText.captionFaint,
                ),
                if (mission.requiresJoinedEvent)
                  Text(t.entrantsOnly, style: AppText.captionFaint),
              ],
            ),
            // Only once it is running: a draft has nobody to have reached it.
            if (mission.status.isOpen || mission.status.isTerminal) ...[
              const SizedBox(height: 12),
              MissionClaimsBar(mission: mission),
            ],
            if (message != null) ...[
              const SizedBox(height: 10),
              Text(
                message,
                style: AppText.caption.copyWith(color: Palette.red),
              ),
            ],
            // The quiz outlives the draft: a live campaign's missions are
            // fixed, but its quiz can still be sent back by a reviewer, and a
            // brand with no way back in could never answer that.
            if (isEditable || mission.template == .brandQuiz) ...[
              const SizedBox(height: 12),
              Align(
                alignment: .centerLeft,
                child: Wrap(
                  spacing: 8,
                  children: [
                    if (mission.template == .brandQuiz)
                      GhostButton(
                        onPressed: () => showQuizEditDialog(
                          context,
                          slug: slug,
                          missionId: mission.id,
                        ),
                        child: Text(t.quiz.open),
                      ),
                    if (isEditable)
                      GhostButton(
                        onPressed: isBusy.value ? null : remove,
                        child: Text(t.remove),
                      ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
