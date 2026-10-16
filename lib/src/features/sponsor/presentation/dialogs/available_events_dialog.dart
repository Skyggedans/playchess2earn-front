import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// Picks the brand's own upcoming events to put into a campaign.
///
/// The list is the server's word: a row it blocked is shown with the reason and
/// cannot be picked, so nobody builds a selection and learns at the end that
/// part of it was never allowed. The attach itself is the campaign notifier's,
/// so what the server answers becomes the page.
Future<void> showAvailableEventsDialog(
  BuildContext context, {
  required String slug,
  required SponsorCampaign campaign,
}) => showDialog<void>(
  context: context,
  builder: (_) => _AvailableEventsDialog(slug: slug, campaignId: campaign.id),
);

class _AvailableEventsDialog extends HookConsumerWidget {
  const _AvailableEventsDialog({required this.slug, required this.campaignId});

  final String slug;
  final int campaignId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.sponsor.brand.campaigns.detail.available;
    final available = ref.watch(availableEventsProvider(slug, campaignId));
    // Watched, not read at the refusal: the youth-category sentence names the
    // brand, and a read of a provider nobody listens to is still loading.
    final brandName = ref.watch(brandProvider(slug)).value?.name;
    final picked = useState<List<String>>(const []);
    final isBusy = useState(false);
    final error = useState<String?>(null);

    void toggle(String id) {
      picked.value = picked.value.contains(id)
          ? picked.value.where((other) => other != id).toList()
          : [...picked.value, id];
    }

    Future<void> submit() async {
      if (isBusy.value || picked.value.isEmpty) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref
            .read(brandCampaignProvider(slug, campaignId).notifier)
            .attach(picked.value);

        if (context.mounted) Navigator.of(context).pop();
      } catch (cause) {
        if (context.mounted) error.value = _refusal(context, brandName, cause);
      } finally {
        isBusy.value = false;
      }
    }

    final message = error.value;

    return AlertDialog(
      title: Text(t.title),
      content: SizedBox(
        width: 480,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: .stretch,
            mainAxisSize: .min,
            children: [
              Text(t.subtitle, style: AppText.captionFaint),
              const SizedBox(height: 12),
              available.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (_, _) => Text(
                  t.loadFailed,
                  style: AppText.caption.copyWith(color: Palette.red),
                ),
                data: (rows) => rows.isEmpty
                    ? Text(t.empty, style: AppText.body)
                    : Column(
                        mainAxisSize: .min,
                        children: [
                          for (final row in rows)
                            _AvailableEventRow(
                              row: row,
                              isPicked: picked.value.contains(
                                row.tournament.id,
                              ),
                              onToggle: () => toggle(row.tournament.id),
                            ),
                        ],
                      ),
              ),
              if (message != null) ...[
                const SizedBox(height: 10),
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
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(t.cancel),
        ),
        GoldButton(
          key: E2eKeys.availableEventsSubmit,
          onPressed: isBusy.value || picked.value.isEmpty ? null : submit,
          child: Text(
            picked.value.isEmpty
                ? t.submitNone
                : t.submit(n: picked.value.length),
          ),
        ),
      ],
    );
  }

  /// The sentence for a refusal. The youth ones are the tournament wizard's own
  /// words, so the same rule never reads two ways.
  String _refusal(BuildContext context, String? brandName, Object cause) {
    final t = context.t.sponsor.brand.campaigns.detail.available;
    final refused = context.t.tournaments.createRefused;

    return switch (apiErrorCodeOf(cause)) {
      'SPONSOR_EVENT_NOT_AVAILABLE' => t.notAvailable,
      'SPONSOR_YOUTH_MONEY_MISSION' => refused.youthMoneyMission,
      'SPONSOR_YOUTH_CATEGORY' => refused.youthCategory(
        brand: brandName ?? refused.thisBrand,
      ),
      _ => t.failed,
    };
  }
}

/// One upcoming event. A blocked one is dimmed and says why; a tap on it does
/// nothing.
class _AvailableEventRow extends StatelessWidget {
  const _AvailableEventRow({
    required this.row,
    required this.isPicked,
    required this.onToggle,
  });

  final SponsorAvailableEvent row;
  final bool isPicked;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.detail.available;
    final event = row.tournament;
    final reason = row.blockedReason;
    final isBlocked = reason != null;

    return InkWell(
      key: E2eKeys.availableEventRow(event.id),
      onTap: isBlocked ? null : onToggle,
      child: Opacity(
        opacity: isBlocked ? 0.45 : 1,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              Checkbox(
                value: isPicked,
                onChanged: isBlocked ? null : (_) => onToggle(),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: .start,
                  mainAxisSize: .min,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            event.name,
                            style: AppText.bodyStrong,
                            maxLines: 1,
                            overflow: .ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        EventClassChip(event.eventClass),
                      ],
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${formatTimeControl(event.timeBaseMs, event.timeIncrementMs)}'
                      ' · ${formatEventDate(event.startsAt, DateTime.now())}'
                      ' · ${context.t.sponsor.events.players(count: formatSponsorCount(event.players))}',
                      style: AppText.captionFaint,
                    ),
                    if (reason != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        switch (reason) {
                          .youthMoneyMission => t.youthMoneyMission,
                          .youthCategory => t.youthCategory,
                          .campaignClosed => t.campaignClosed,
                          .unknown => t.unknownBlock,
                        },
                        style: AppText.caption.copyWith(color: Palette.caution),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
