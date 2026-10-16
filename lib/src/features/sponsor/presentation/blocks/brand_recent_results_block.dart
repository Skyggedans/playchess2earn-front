import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/sponsor_event_row.dart';

/// The brand's finished events, winner and all.
///
/// A card of its own below the list rather than a group inside it: what a
/// visitor wants from a finished event is who won, which is a different
/// question from what to join. Nothing is drawn for a brand with no finished
/// event yet.
class BrandRecentResultsBlock extends StatelessWidget {
  const BrandRecentResultsBlock({
    super.key,
    required this.past,
    required this.onOpenEvent,
  });

  final List<SponsorEvent> past;
  final void Function(SponsorEvent event) onOpenEvent;

  @override
  Widget build(BuildContext context) {
    if (past.isEmpty) return const SizedBox.shrink();

    return SurfaceCard(
      key: E2eKeys.sponsorRecentResults,
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 8),
            child: Text(
              context.t.sponsor.events.recentResults,
              style: AppText.h2,
            ),
          ),
          for (final event in past)
            SponsorEventRow(
              event: event,
              tone: .past,
              onTap: () => onOpenEvent(event),
            ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}
