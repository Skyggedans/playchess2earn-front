import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/hooks.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/dialogs/puzzle_entry_dialog.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/hub_frame.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/widgets/puzzle_mode_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// The puzzles lobby: who you are at puzzles, the free daily warm-up, the four
/// arenas, and how the week is going.
///
/// Signed out it is a showcase instead, in the same shell (EG-881): the hub is
/// a player's own, so a guest is shown what puzzles are and the way in rather
/// than being bounced to the full-bleed sign-in.
class PuzzlesPage extends ConsumerWidget {
  const PuzzlesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final auth = ref.watch(currentUserProvider);

    // While the session settles neither page is right yet: a member would see
    // the showcase blink before their hub, a guest the hub's spinner forever.
    if (auth.isLoading && !auth.hasValue) {
      return const _PuzzlesFrame(child: _HubLoading());
    }

    if (auth.value == null) {
      return const _PuzzlesFrame(child: PuzzlesShowcase());
    }

    return const _SignedInHub();
  }
}

/// The page's own backdrop and insets, shared by the hub and the showcase.
class _PuzzlesFrame extends StatelessWidget {
  const _PuzzlesFrame({required this._child});

  final Widget _child;

  @override
  Widget build(BuildContext context) {
    final isPhone = HubFrame.isPhone(context);

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          // `.app-wrap` in frames.css: 28/56 on the desktop frame, 18/40 on
          // the phone — the hub's own insets, not the shared page default.
          top: isPhone ? 18 : 28,
          bottom: isPhone ? 40 : 56,
          child: _child,
        ),
      ),
    );
  }
}

class _SignedInHub extends HookConsumerWidget {
  const _SignedInHub();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final hub = ref.watch(puzzleHubProvider);
    final isBusy = useState(false);

    // The live rail is a picture of the queue, and a queue moves: a table
    // that filled a minute ago would otherwise keep ticking its ⏳ here until
    // the player left the page. `when` keeps the last data while the refresh
    // is in flight — and when it fails — so the page does not blink and a
    // dropped tick does not swap a hub with money on it for an error line. It
    // lives here rather than in the block because the block is only mounted
    // while there are seats — a rail that emptied would never come back.
    useInterval(
      () => ref.invalidate(puzzleHubProvider),
      const Duration(seconds: 30),
    );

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

    return _PuzzlesFrame(
      child: hub.when(
        // A refresh that fails keeps the hub it had: the next tick asks
        // again, and the error screen is for a page that never loaded.
        skipError: true,
        loading: () => const _HubLoading(),
        error: (_, _) => const _HubError(),
        data: (data) =>
            _HubBody(hub: data, isBusy: isBusy.value, onSolveFree: startFree),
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
    final isPhone = HubFrame.isPhone(context);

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
        children: [
          hero,
          SizedBox(height: isPhone ? 18 : 22),
          free,
        ],
      ),
      // `1.6fr 1fr` in the mockup, which is exactly 8:5 — the free card was a
      // fixed 340 and so kept shrinking away from the design as the column grew.
      wide: (_) => Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(flex: 8, child: hero),
          const SizedBox(width: 22),
          Expanded(flex: 5, child: free),
        ],
      ),
    );

    final resumableSessionId = hub.resumableSessionId;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        // Money already down comes before anything the page might sell: a
        // session left mid-way is the first thing on the hub, above the hero.
        if (resumableSessionId != null)
          PuzzleResumeStrip(sessionId: resumableSessionId),
        // `.puz-hero { margin: 24px 0 36px }` sits on top of `.app-wrap`'s
        // own inset, so the hero starts 52 below the nav, not 28. The margin
        // is the hero's, not the page's: the mockup has no resume strip, and
        // a strip is money already down, so it keeps the top of the page and
        // the hero keeps its own room beneath it — its own and no more, the
        // way two adjacent margins collapse into the larger in the mockup's
        // box model rather than adding up to a gap wider than any on the hub.
        SizedBox(height: HubFrame.heroTopMargin(context)),
        masthead,
        SizedBox(height: isPhone ? 28 : 36),
        // `space-between` in the mockup, which on a phone is a promise the
        // strings have to keep. The lede takes what it needs and the title
        // takes the rest, so a longer translation truncates instead of
        // running off the edge. `align-items: baseline`, too: a 16px lede
        // bottom-aligned against a 26px title sits four pixels under its
        // baseline.
        Row(
          crossAxisAlignment: .baseline,
          textBaseline: .alphabetic,
          children: [
            Expanded(
              child: Text(
                t.sectionTitle,
                style: HubFrame.sectionTitle(context),
                maxLines: 1,
                overflow: .ellipsis,
              ),
            ),
            const SizedBox(width: 12),
            // `.muted` with no size of its own: the lede inherits the
            // body's 16, the same dim ink — a caption would read as a footnote.
            Text(t.sectionLede, style: AppText.bodyDim.copyWith(fontSize: 16)),
          ],
        ),
        const SizedBox(height: 14),
        const FairPlayBanner(),
        const SizedBox(height: 16),
        // The design pins the column count to widths rather than to a minimum
        // tile: four arenas, two below a laptop, one on a phone. A minimum
        // width cannot reproduce that ladder — it puts three across the band
        // where the mockup has never had anything but two.
        SteppedColumns(
          columns: 4,
          narrower: {Breakpoints.smallPhone: 1, Breakpoints.laptop: 2},
          spacing: isPhone ? 12 : 16,
          runSpacing: isPhone ? 12 : 16,
          // `1fr` tracks are equal height; a row of cards ending at four
          // different depths is the giveaway that they were not.
          isStretched: true,
          children: [
            for (final mode in _arenas(hub))
              PuzzleModeCard(
                key: ValueKey(mode.key),
                mode: mode,
                onPlay: (_) => showPuzzleEntryDialog(context, mode),
              ),
          ],
        ),
        const SizedBox(height: 18),
        // `1.1fr 1fr`, gap 18 — the week's numbers earn the wider half.
        AdaptiveArea(
          at: Breakpoints.laptop,
          narrow: (_) => Column(
            crossAxisAlignment: .stretch,
            children: [
              MyPuzzleStatsBlock(stats: hub.stats),
              SizedBox(height: isPhone ? 14 : 18),
              TopEarnersBlock(leaderboard: hub.leaderboard),
            ],
          ),
          wide: (_) => Row(
            crossAxisAlignment: .start,
            children: [
              Expanded(flex: 11, child: MyPuzzleStatsBlock(stats: hub.stats)),
              const SizedBox(width: 18),
              Expanded(
                flex: 10,
                child: TopEarnersBlock(leaderboard: hub.leaderboard),
              ),
            ],
          ),
        ),
        if (hub.openSeats.isNotEmpty) ...[
          const SizedBox(height: 18),
          LiveSeatsBlock(
            seats: hub.openSeats,
            serverNow: hub.serverNow,
            onJoin: (seat) {
              // A seat in a mode this build does not know decodes to
              // `.unknown`, which the hub's mode list never carries; its card
              // still renders, and its Join must do nothing rather than throw.
              final mode = hub.modes.firstWhereOrNull(
                (m) => m.key == seat.mode,
              );

              if (mode == null) return;

              // Joining a seat means playing at its stake — the dialog opens
              // on that amount rather than asking the player to find it — and
              // at its table: the strip can hold two tables at one stake, and
              // the pairing would otherwise pick between them by rating.
              showPuzzleEntryDialog(
                context,
                mode,
                initialStake: seat.stake,
                tableId: seat.tableId,
              );
            },
          ),
        ],
      ],
    );
  }
}

/// The arenas the grid shows, in the order the design pins them.
///
/// Two things the wire does not decide. The free puzzle is left out: it already
/// owns the masthead card, and a fifth tile would repeat that call to action
/// while making the section's own "4 ways to earn" untrue. And the order is the
/// mockup's — duel, tournament, rush, race — not the enum's, which happens to
/// start at the mode that isn't here. A mode the design has not placed yet still
/// renders, at the end, rather than disappearing.
List<PuzzleModeInfo> _arenas(PuzzleHub hub) {
  const placed = [
    PuzzleMode.duel,
    PuzzleMode.tournament,
    PuzzleMode.rush,
    PuzzleMode.race,
  ];

  final arenas = hub.modes.where(
    (mode) => mode.key != PuzzleMode.free && mode.key != PuzzleMode.unknown,
  );

  return [
    ...placed.expand((key) => arenas.where((mode) => mode.key == key)),
    ...arenas.where((mode) => !placed.contains(mode.key)),
  ];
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
