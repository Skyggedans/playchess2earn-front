import 'package:flutter/material.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournament_schedule_controller.dart';
import 'package:playchess2earn/src/features/tournaments/application/tournaments_provider.dart';
import 'package:playchess2earn/src/features/tournaments/presentation/blocks/arena_faq_block.dart';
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
                    child: schedule.when(
                      loading: () => const _ScheduleLoading(),
                      error: (_, _) => _ScheduleError(message: t.errors.load),
                      data: (page) => page.items.isEmpty
                          ? const _ScheduleEmpty()
                          : ScheduleListBlock(
                              items: page.items,
                              isGroupedByDay: state.view != .day,
                              onOpen: (card) =>
                                  TournamentRoute(card.id).go(context),
                            ),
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
