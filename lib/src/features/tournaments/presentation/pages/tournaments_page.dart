import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_faq_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/day_timeline_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/month_calendar_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_record_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/top_players_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/week_timeline_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/schedule_filters_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/schedule_list_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/schedule_toolbar_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';

/// The tournaments lobby: what is on today, this week and this month, and the
/// way into creating your own.
class TournamentsPage extends ConsumerWidget {
  const TournamentsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments;
    final state = ref.watch(tournamentScheduleControllerProvider);
    final schedule = ref.watch(tournamentScheduleProvider(state.toFilter()));

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(
              maxWidth: AppLayout.contentMaxWidth,
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppLayout.contentSidePadding,
                24,
                AppLayout.contentSidePadding,
                AppLayout.contentBottomPadding,
              ),
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Row(
                    children: [
                      Text(t.title, style: AppText.display),
                      const Spacer(),
                      GoldButton(
                        onPressed: () => showTournamentCreateDialog(context),
                        child: Row(
                          mainAxisSize: .min,
                          children: [
                            const Icon(Icons.add_rounded, size: 17),
                            const SizedBox(width: 8),
                            Text(t.create),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  const ScheduleToolbarBlock(),
                  const SizedBox(height: 14),
                  const ScheduleFiltersBlock(),
                  const SizedBox(height: 18),
                  SurfaceCard(
                    padding: const EdgeInsets.all(12),
                    // A month is served by the per-day aggregate rather than
                    // the schedule itself: a month holds thousands of events,
                    // and paging them all to draw a count is absurd.
                    child: state.view == .month
                        ? MonthCalendarBlock(from: state.from, to: state.to)
                        : schedule.when(
                            loading: () => const _ScheduleLoading(),
                            error: (_, _) =>
                                _ScheduleError(message: t.errors.load),
                            data: (page) => page.items.isEmpty
                                ? const _ScheduleEmpty()
                                : _SchedulePanel(
                                    state: state,
                                    items: page.items,
                                    onOpen: (card) =>
                                        TournamentRoute(card.id).go(context),
                                  ),
                          ),
                  ),
                  const SizedBox(height: 24),
                  // Side by side on a wide window, stacked when there is no
                  // room — neither is the reason anyone opened the lobby, so
                  // both give way to the schedule above them.
                  Adaptive(
                    compact: (_) => const Column(
                      crossAxisAlignment: .stretch,
                      children: [
                        TopPlayersBlock(),
                        SizedBox(height: 18),
                        MyRecordBlock(),
                      ],
                    ),
                    large: (_) => const Row(
                      crossAxisAlignment: .start,
                      children: [
                        Expanded(child: TopPlayersBlock()),
                        SizedBox(width: 18),
                        Expanded(child: MyRecordBlock()),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                  const ArenaFaqBlock(),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// The schedule in whichever shape the toolbar asked for.
class _SchedulePanel extends StatelessWidget {
  const _SchedulePanel({
    required this.state,
    required this.items,
    required this.onOpen,
  });

  final TournamentScheduleState state;
  final List<TournamentCard> items;
  final ValueChanged<TournamentCard> onOpen;

  @override
  Widget build(BuildContext context) {
    // A timeline needs horizontal room it does not have on a phone, so the
    // narrow layout always reads as a list. Losing the clash view is better
    // than a grid nobody can read.
    return Adaptive(
      compact: (_) => ScheduleListBlock(
        items: items,
        isGroupedByDay: state.view != .day,
        onOpen: onOpen,
      ),
      large: (_) => switch ((state.view, state.layout)) {
        (_, TournamentScheduleLayout.list) => ScheduleListBlock(
          items: items,
          isGroupedByDay: state.view != .day,
          onOpen: onOpen,
        ),
        (TournamentScheduleView.day, _) => DayTimelineBlock(
          items: items,
          onOpen: onOpen,
          serverNow: items.first.serverNow,
        ),
        _ => WeekTimelineBlock(
          items: items,
          from: state.from,
          onOpen: onOpen,
        ),
      },
    );
  }
}

class _ScheduleLoading extends StatelessWidget {
  const _ScheduleLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 64),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _ScheduleError extends StatelessWidget {
  const _ScheduleError({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 56),
      child: Center(child: Text(message, style: AppText.bodyDim)),
    );
  }
}

class _ScheduleEmpty extends ConsumerWidget {
  const _ScheduleEmpty();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.empty;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 48, horizontal: 16),
      child: Column(
        children: [
          const GlyphBadge(icon: Icons.emoji_events_rounded, boxSize: 52),
          const SizedBox(height: 16),
          Text(t.title, style: AppText.h3),
          const SizedBox(height: 8),
          Text(t.subtitle, style: AppText.bodyDim, textAlign: .center),
          const SizedBox(height: 18),
          GoldButton(
            onPressed: () => showTournamentCreateDialog(context),
            child: Text(t.action),
          ),
        ],
      ),
    );
  }
}
