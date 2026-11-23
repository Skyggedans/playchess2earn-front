import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pf_bits.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/domain/enums/sponsor_enums.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// The most events one attach takes: the contract refuses 51 with a bare 400.
const _maxPicks = 50;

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
  builder: (_) => AvailableEventsDialog(slug: slug, campaignId: campaign.id),
);

class AvailableEventsDialog extends HookConsumerWidget {
  const AvailableEventsDialog({
    super.key,
    required this.slug,
    required this.campaignId,
  });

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
      if (picked.value.contains(id)) {
        picked.value = picked.value.where((other) => other != id).toList();
      } else if (picked.value.length < _maxPicks) {
        picked.value = [...picked.value, id];
      }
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
        if (context.mounted) {
          // The list the picks came from is out of date: reading it again is
          // what "Reload the list" asks for, and the stale ids must not be
          // sent a second time.
          if (apiErrorCodeOf(cause) == 'SPONSOR_EVENT_NOT_AVAILABLE') {
            picked.value = const [];
            ref.invalidate(availableEventsProvider(slug, campaignId));
          }

          error.value = _refusal(context, brandName, cause);
        }
      } finally {
        if (context.mounted) isBusy.value = false;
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
                error: (_, _) => PfError(
                  t.loadFailed,
                  onRetry: () =>
                      ref.invalidate(availableEventsProvider(slug, campaignId)),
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
                              isFull:
                                  picked.value.length >= _maxPicks &&
                                  !picked.value.contains(row.tournament.id),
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
    required this.isFull,
    required this.onToggle,
  });

  final SponsorAvailableEvent row;
  final bool isPicked;

  /// The pick limit is reached and this row is not among the picks.
  final bool isFull;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.detail.available;
    final event = row.tournament;
    final reason = row.blockedReason;
    final isBlocked = reason != null;
    final isDisabled = isBlocked || isFull;

    // The state, said first and once: a bare Checkbox beside a column of Texts
    // read the name and the class and said nothing about whether the box was
    // ticked, which is the one thing this dialog is for. Only the state, since
    // the container's own texts are read after it — a label repeating the name
    // would have a screen reader say it twice.
    return Semantics(
      container: true,
      label: reason != null
          ? t.rowBlocked(reason: _reasonLabel(context, reason))
          : isPicked
          ? t.rowPicked
          : t.rowUnpicked,
      child: InkWell(
        key: E2eKeys.availableEventRow(event.id),
        onTap: isDisabled ? null : onToggle,
        child: Opacity(
          opacity: isDisabled ? 0.45 : 1,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Checkbox(
                  value: isPicked,
                  onChanged: isDisabled ? null : (_) => onToggle(),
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
                          _reasonLabel(context, reason),
                          style: AppText.caption.copyWith(
                            color: Palette.caution,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Why a row cannot be added, in the words the row itself shows — one source,
/// so the sentence a screen reader hears and the one on the page are the same.
String _reasonLabel(BuildContext context, SponsorEventBlockedReason reason) {
  final t = context.t.sponsor.brand.campaigns.detail.available;

  return switch (reason) {
    .youthMoneyMission => t.youthMoneyMission,
    .youthCategory => t.youthCategory,
    .campaignClosed => t.campaignClosed,
    .eventAfterTerm => t.afterTerm,
    .unknown => t.unknownBlock,
  };
}
