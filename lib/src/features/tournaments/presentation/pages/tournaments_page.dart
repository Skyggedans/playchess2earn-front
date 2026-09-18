import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_reminder_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/domain/entities/tournaments.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_faq_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/day_timeline_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/live_translations_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/month_calendar_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/my_record_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/schedule_filters_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/schedule_list_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/schedule_toolbar_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/top_players_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/week_timeline_block.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/dialogs/tournament_create_dialog.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/tournament_format.dart';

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
        child: PageContent(
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              const _LobbyHeader(),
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
                        error: (_, _) => _ScheduleError(message: t.errors.load),
                        data: (page) => page.items.isEmpty
                            ? _ScheduleEmpty(after: state.to)
                            : Column(
                                crossAxisAlignment: .stretch,
                                children: [
                                  _SchedulePanel(
                                    state: state,
                                    items: page.items,
                                    onOpen: (card) =>
                                        TournamentRoute(card.id).go(context),
                                  ),
                                  _SchedulePager(page: page),
                                ],
                              ),
                      ),
              ),
              const SizedBox(height: 24),
              // Side by side on a wide window, stacked when there is no
              // room — neither is the reason anyone opened the lobby, so
              // both give way to the schedule above them.
              AdaptiveArea(
                at: Breakpoints.desktop,
                narrow: (_) => const Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    TopPlayersBlock(),
                    SizedBox(height: 18),
                    MyRecordBlock(),
                  ],
                ),
                wide: (_) => const Row(
                  crossAxisAlignment: .start,
                  children: [
                    Expanded(child: TopPlayersBlock()),
                    SizedBox(width: 18),
                    Expanded(child: MyRecordBlock()),
                  ],
                ),
              ),
              const SizedBox(height: 24),
              // The mockup's bottom row: the FAQ explains the format, the
              // translations panel shows the format happening.
              AdaptiveArea(
                at: Breakpoints.desktop,
                narrow: (_) => const Column(
                  crossAxisAlignment: .stretch,
                  children: [
                    ArenaFaqBlock(),
                    SizedBox(height: 24),
                    LiveTranslationsBlock(),
                  ],
                ),
                wide: (_) => const Row(
                  crossAxisAlignment: .start,
                  children: [
                    Expanded(flex: 3, child: ArenaFaqBlock()),
                    SizedBox(width: 24),
                    Expanded(flex: 2, child: LiveTranslationsBlock()),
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

/// The title and the way into creating one.
///
/// On a phone the button takes its own full-width row, as the mockup does: side
/// by side the pair needs 485 px, and a 390 px phone gives the content area
/// 358 — the header overflowed by 127 px.
class _LobbyHeader extends StatelessWidget {
  const _LobbyHeader();

  @override
  Widget build(BuildContext context) {
    final t = context.t.tournaments;

    final title = Text(t.title, style: AppText.display);

    final create = GoldButton(
      onPressed: () => showTournamentCreateDialog(context),
      child: Row(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.add_rounded, size: 17),
          const SizedBox(width: 8),
          Text(t.create),
        ],
      ),
    );

    return AdaptiveArea(
      at: Breakpoints.phone,
      narrow: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [
          title,
          const SizedBox(height: 12),
          Row(children: [Expanded(child: create)]),
        ],
      ),
      wide: (_) => Row(children: [title, const Spacer(), create]),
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
    // than a grid nobody can read — but a tablet has the room, and the mockup
    // keeps the calendar there rather than falling back this early.
    return AdaptiveArea(
      at: Breakpoints.phone,
      narrow: (_) => ScheduleListBlock(
        items: items,
        isGroupedByDay: state.view != .day,
        from: state.from,
        to: state.to,
        onOpen: onOpen,
      ),
      wide: (_) => switch ((state.view, state.layout)) {
        (_, TournamentScheduleLayout.list) => ScheduleListBlock(
          items: items,
          isGroupedByDay: state.view != .day,
          from: state.from,
          to: state.to,
          onOpen: onOpen,
        ),
        (TournamentScheduleView.day, _) => DayTimelineBlock(
          items: items,
          onOpen: onOpen,
          serverNow: items.first.serverNow,
        ),
        _ => WeekTimelineBlock(items: items, from: state.from, onOpen: onOpen),
      },
    );
  }
}

/// Moves between pages of the window, and says what is being shown.
///
/// Renders nothing when everything fits, which is the common case — a day with
/// fewer than fifty tournaments needs no controls. Before this the schedule
/// asked for fifty rows, was told the real total, and showed neither the rest
/// nor the fact that there was a rest.
class _SchedulePager extends ConsumerWidget {
  const _SchedulePager({required this.page});

  final TournamentPage page;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pages = (page.total / page.size).ceil();

    if (pages <= 1) {
      return const SizedBox.shrink();
    }

    final controller = ref.read(tournamentScheduleControllerProvider.notifier);
    final first = page.page * page.size + 1;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Align(
        alignment: Alignment.centerRight,
        child: PaginationBar(
          current: page.page,
          total: pages,
          label: context.t.tournaments.paging.range(
            from: '$first',
            to: '${first + page.items.length - 1}',
            total: '${page.total}',
          ),
          onFirst: () => controller.setPage(0),
          onPrevious: () => controller.setPage(page.page - 1),
          onNext: () => controller.setPage(page.page + 1),
          onLast: () => controller.setPage(pages - 1),
        ),
      ),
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

/// Nothing in this window — so say when the next thing is, and offer to tell
/// them when it opens.
///
/// The mockup names an upcoming event here rather than only apologising. The
/// reminder is per-event, which is the only kind the product has: "tell me about
/// new events" in general has no subscription behind it, and a button that
/// promised one would be a lie.
class _ScheduleEmpty extends ConsumerWidget {
  const _ScheduleEmpty({required this.after});

  /// End of the window that came back empty — the next event starts after it.
  final DateTime after;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.empty;
    final next = ref.watch(nextTournamentProvider(after)).value;

    return EmptyState(
      title: t.title,
      subtitle: next == null
          ? t.subtitle
          : t.nextUp(
              name: next.name,
              when: formatLead(
                context,
                next.startsAt.difference(next.serverNow),
              ),
            ),
      icon: Icons.emoji_events_rounded,
      size: .full,
      action: Row(
        mainAxisSize: .min,
        spacing: 10,
        children: [
          GoldButton(
            onPressed: () => showTournamentCreateDialog(context),
            child: Text(t.action),
          ),
          if (next != null) _NotifyButton(tournament: next),
        ],
      ),
    );
  }
}

/// "Notify me about new events" — a reminder on the event the line above names.
class _NotifyButton extends ConsumerWidget {
  const _NotifyButton({required this.tournament});

  final TournamentCard tournament;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.tournaments.empty;
    final controller = ref.watch(tournamentReminderControllerProvider.notifier);

    ref.watch(tournamentReminderControllerProvider);

    final isReminded = controller.isReminded(
      tournament.id,
      fromServer: tournament.isReminded,
    );

    return GhostButton(
      onPressed: isReminded
          ? null
          : () => controller.toggle(tournament.id, isReminded: false),
      child: Text(isReminded ? t.notified : t.notify),
    );
  }
}
