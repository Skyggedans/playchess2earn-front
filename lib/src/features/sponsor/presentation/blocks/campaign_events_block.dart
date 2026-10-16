import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/network/api/api_error_code.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/sponsor/application/sponsor_provider.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/dialogs/available_events_dialog.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/campaign_event_row.dart';

/// The tournaments this campaign paid for, and the brand's way to add more.
///
/// The link is the typed route rather than an import of the tournaments
/// feature: a page is not a widget somebody else's feature has to export.
///
/// Adding is offered on a draft and on a live campaign that still takes events;
/// taking an event out only on a draft, because a live campaign's events are
/// part of what it promised. Both are the brand's spend, so a role that may not
/// spend sees the list and nothing to press.
class CampaignEventsBlock extends HookConsumerWidget {
  const CampaignEventsBlock({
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
    final t = context.t.sponsor.brand.campaigns.detail;
    final isBusy = useState(false);
    final error = useState<String?>(null);

    final canAdd =
        _canSpend && (_campaign.status.isEditable || _campaign.takesEvents);

    final canRemove = _canSpend && _campaign.status.isEditable;
    final message = error.value;

    Future<void> remove(String tournamentId) async {
      if (isBusy.value) return;

      isBusy.value = true;
      error.value = null;

      try {
        await ref
            .read(brandCampaignProvider(_slug, _campaign.id).notifier)
            .detach(tournamentId);
      } catch (cause) {
        error.value = apiErrorCodeOf(cause) == 'SPONSOR_EVENT_HAS_MISSIONS'
            ? t.removeHasMissions
            : t.removeFailed;
      } finally {
        isBusy.value = false;
      }
    }

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.eventsTitle, style: AppText.h2),
          if (canAdd || _campaign.takesEvents) ...[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                if (canAdd)
                  GoldButton(
                    key: E2eKeys.campaignAddEvents,
                    onPressed: () => showAvailableEventsDialog(
                      context,
                      slug: _slug,
                      campaign: _campaign,
                    ),
                    child: Text(t.addEvents),
                  ),
                if (_canSpend && _campaign.takesEvents)
                  GhostButton(
                    key: E2eKeys.campaignNewEvent,
                    onPressed: () => BrandLaunchRoute(
                      _slug,
                      campaign: '${_campaign.id}',
                    ).go(context),
                    child: Text(t.newEvent),
                  ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          if (_campaign.events.isEmpty)
            EmptyState.line(t.eventsEmpty, padding: EdgeInsets.zero)
          else
            for (final event in _campaign.events)
              CampaignEventRow(
                event: event,
                onOpen: () => TournamentRoute(event.tournamentId).go(context),
                onRemove: canRemove && !isBusy.value
                    ? () => remove(event.tournamentId)
                    : null,
              ),
          if (message != null)
            Text(message, style: AppText.caption.copyWith(color: Palette.red)),
        ],
      ),
    );
  }
}
