import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/campaign_event_row.dart';

/// The tournaments this campaign paid for.
///
/// The link is the typed route rather than an import of the tournaments
/// feature: a page is not a widget somebody else's feature has to export.
class CampaignEventsBlock extends StatelessWidget {
  const CampaignEventsBlock({super.key, required this._campaign});

  final SponsorCampaign _campaign;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.brand.campaigns.detail;

    return SurfaceCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Text(t.eventsTitle, style: AppText.h2),
          const SizedBox(height: 14),
          if (_campaign.events.isEmpty)
            EmptyState.line(t.eventsEmpty, padding: EdgeInsets.zero)
          else
            for (final event in _campaign.events)
              CampaignEventRow(
                event: event,
                onOpen: () => TournamentRoute(event.tournamentId).go(context),
              ),
        ],
      ),
    );
  }
}
