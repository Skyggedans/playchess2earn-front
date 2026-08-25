import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/dialogs/puzzle_entry_dialog.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_mode_card.dart';

/// The puzzles lobby: who you are at puzzles, the free daily warm-up, the four
/// arenas, and how the week is going.
class PuzzlesPage extends HookConsumerWidget {
  const PuzzlesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(puzzleHubProvider);
    final isBusy = useState(false);

    Future<void> startFree() async {
      if (isBusy.value) return;

      isBusy.value = true;

      try {
        final session = await ref.read(startFreePuzzleUseCaseProvider).call();

        if (context.mounted) {
          PuzzleSessionRoute(session.id).go(context);
        }
      } catch (_) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(context.t.puzzles.errors.noPuzzles)),
          );
        }
      } finally {
        isBusy.value = false;
      }
    }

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
              child: hub.when(
                loading: () => const _HubLoading(),
                error: (_, _) => const _HubError(),
                data: (data) => _HubBody(
                  hub: data,
                  isBusy: isBusy.value,
                  onSolveFree: startFree,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _HubBody extends StatelessWidget {
  const _HubBody({
    required this.hub,
    required this.isBusy,
    required this.onSolveFree,
  });

  final PuzzleHub hub;
  final bool isBusy;
  final VoidCallback onSolveFree;

  @override
  Widget build(BuildContext context) {
    final t = context.t.puzzles.modes;

    final hero = PuzzleHeroBlock(
      rating: hub.rating,
      dayStreak: hub.dayStreak,
      earned7d: hub.earned7d,
    );

    final free = FreePuzzleCard(
      dayStreak: hub.dayStreak,
      isAvailable: hub.isFreeAvailable,
      isBusy: isBusy,
      onSolve: onSolveFree,
    );

    // The free card is a peer of the headline on a wide window and drops below
    // it when there is no room, which keeps the primary action above the fold
    // on a phone.
    final masthead = AdaptiveArea(
      at: Breakpoints.laptop,
      narrow: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [hero, const SizedBox(height: 22), free],
      ),
      wide: (_) => Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(child: hero),
          const SizedBox(width: 22),
          SizedBox(width: 340, child: free),
        ],
      ),
    );

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        masthead,
        const SizedBox(height: 34),
        Row(
          crossAxisAlignment: .end,
          children: [
            Text(t.sectionTitle, style: AppText.h2),
            const Spacer(),
            Text(t.sectionLede, style: AppText.caption),
          ],
        ),
        const SizedBox(height: 14),
        const FairPlayBanner(),
        const SizedBox(height: 16),
        AdaptiveColumns(
          minItemWidth: 260,
          maxColumns: 4,
          spacing: 16,
          runSpacing: 16,
          children: [
            for (final mode in hub.modes.where(
              (m) => m.key != PuzzleMode.unknown,
            ))
              PuzzleModeCard(
                key: ValueKey(mode.key),
                mode: mode,
                onPlay: (_) => mode.key == PuzzleMode.free
                    ? onSolveFree()
                    : showPuzzleEntryDialog(context, mode),
              ),
          ],
        ),
        if (hub.openSeats.isNotEmpty) ...[
          const SizedBox(height: 22),
          LiveSeatsBlock(
            seats: hub.openSeats,
            onJoin: (seat) {
              final mode = hub.modes.firstWhere((m) => m.key == seat.mode);

              showPuzzleEntryDialog(context, mode);
            },
          ),
        ],
        const SizedBox(height: 22),
        AdaptiveArea(
          at: Breakpoints.laptop,
          narrow: (_) => Column(
            crossAxisAlignment: .stretch,
            children: [
              MyPuzzleStatsBlock(stats: hub.stats),
              const SizedBox(height: 16),
              TopEarnersBlock(leaderboard: hub.leaderboard),
            ],
          ),
          wide: (_) => Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(child: MyPuzzleStatsBlock(stats: hub.stats)),
              const SizedBox(width: 16),
              Expanded(child: TopEarnersBlock(leaderboard: hub.leaderboard)),
            ],
          ),
        ),
      ],
    );
  }
}

class _HubLoading extends StatelessWidget {
  const _HubLoading();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 120),
      child: Center(child: CircularProgressIndicator()),
    );
  }
}

class _HubError extends StatelessWidget {
  const _HubError();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 120),
      child: Center(
        child: Text(context.t.puzzles.errors.generic, style: AppText.bodyDim),
      ),
    );
  }
}
