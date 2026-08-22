import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/widgets/sponsor_event_row.dart';

/// Everything the brand has funded, grouped live / upcoming / past.
///
/// The grouping arrives from the server already done, so the client never has
/// to decide where the boundary between "upcoming" and "live" falls — that
/// boundary moves with the clock, and two answers to it on one page is how a
/// row ends up in both lists.
class BrandEventsBlock extends StatelessWidget {
  const BrandEventsBlock({
    super.key,
    required this.page,
    required this.onOpenEvent,
  });

  final SponsorProfile page;
  final void Function(SponsorEvent event) onOpenEvent;

  @override
  Widget build(BuildContext context) {
    final t = context.t.sponsor.events;

    return SurfaceCard(
      padding: EdgeInsets.zero,
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 4),
            child: Row(
              children: [
                Expanded(child: Text(t.title, style: AppText.h2)),
                Pill(child: Text(t.total(count: page.totalTournaments))),
              ],
            ),
          ),
          if (!page.hasEvents)
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 18, 18, 24),
              child: Column(
                crossAxisAlignment: .start,
                mainAxisSize: .min,
                children: [
                  Text(t.empty, style: AppText.bodyStrong),
                  const SizedBox(height: 4),
                  Text(t.emptyHint, style: AppText.caption),
                ],
              ),
            ),
          _Group(
            label: t.live,
            tone: .live,
            events: page.live,
            onOpenEvent: onOpenEvent,
          ),
          _Group(
            label: t.upcoming,
            tone: .upcoming,
            events: page.upcoming,
            onOpenEvent: onOpenEvent,
          ),
          _Group(
            label: t.past,
            tone: .past,
            events: page.past,
            onOpenEvent: onOpenEvent,
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group({
    required this.label,
    required this.tone,
    required this.events,
    required this.onOpenEvent,
  });

  final String label;
  final SponsorEventTone tone;
  final List<SponsorEvent> events;
  final void Function(SponsorEvent event) onOpenEvent;

  @override
  Widget build(BuildContext context) {
    if (events.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: .stretch,
      mainAxisSize: .min,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 18, 8),
          child: Row(
            children: [
              Text(
                tone == .live
                    ? '● ${label.toUpperCase()}'
                    : label.toUpperCase(),
                style: AppText.label.copyWith(
                  color: tone == .live ? Palette.red : Palette.inkFaint,
                ),
              ),
              const SizedBox(width: 10),
              const Expanded(child: Divider(height: 1)),
            ],
          ),
        ),
        for (final event in events)
          SponsorEventRow(
            event: event,
            tone: tone,
            onTap: () => onOpenEvent(event),
          ),
      ],
    );
  }
}
