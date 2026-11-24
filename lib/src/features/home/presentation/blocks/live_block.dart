import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';
import 'package:playchess2earn/src/features/create_game/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/domain/entities/live_snapshot.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';

/// `.live-head` wraps at 680 (`design/homepage.css:704`). Stated exactly rather
/// than snapped to `Breakpoints.phone`: 720 would drop "Open Watch →" onto its
/// own line on an iPad, where the mockup keeps the header one row — the same
/// call `.why-grid` and `.foot-bottom` make.
///
/// Over [uiZoom], like every rung: 680 is the mockup's own real pixels and
/// what it is compared against is a logical width. Dividing is what makes
/// it fire at a real 680 — writing the bare 680 fired at a real 816.
const _wrapBelow = 680 / uiZoom;

/// The glyph on a mode chip, tinted like the label beside it. The leading
/// "all" chip takes the mockup's four-square grid.
Widget _chipIcon(GameVariant? variant, Color color) => variant == null
    ? Icon(Icons.grid_view_rounded, size: 15, color: color)
    : GameVariantIcon(variant: variant, size: 15, color: color);

/// A chip's name with its count beside it, or the name alone while there is no
/// count to give.
String _chipLabel(String name, int? count) =>
    count == null ? name : '$name $count';

/// Home shows at most this many cards from the top-games snapshot.
const _maxCards = 6;

/// `.live-sec` — "Live now" spectate grid fed by the public top-games
/// snapshot (`/topic/games/live`); each visible card additionally follows its
/// game's own topic for per-move realtime updates.
class LiveBlock extends HookConsumerWidget {
  const LiveBlock({super.key});

  /// On each card-shaped placeholder the block waits in, for a test to count.
  static const skeletonCardKey = ValueKey<String>('live-skeleton-card');

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filter = useState<GameVariant?>(null);
    final liveAsync = ref.watch(liveGamesProvider);
    final games = liveAsync.value ?? const IListConst<GameState>([]);

    // The snapshot is capped at [liveSnapshotCap] boards, so counting it says
    // "30 games in progress" on a platform running three hundred. The honest
    // total rides its own frame; until that frame lands the snapshot's length
    // is the best the page has — and where it is sitting on the cap, it is a
    // floor rather than a total and is written as one.
    final pulse = ref.watch(watchPulseProvider).value;

    // No frame has arrived yet, so an empty list means "not known", not "none".
    // Saying "no live games" here — and counting zero of them — reported the
    // feed as empty before it had been asked.
    //
    // A failure being read again after Try again is resolving too, not failed.
    final isFailed = liveAsync.hasError && !liveAsync.isLoading;
    final isResolving = !liveAsync.hasValue && !isFailed;

    final drawable = games.where((g) => g.id != null && g.fen != null).toList();

    // The chips are the variants on the boards right now, each with how many
    // of them — counted over what the grid can draw, so a chip never promises
    // a board the grid then leaves out. A fixed five offered Atomic with no
    // atomic game anywhere and never offered Horde at all (EG-842).
    final counts = drawable.fold(<GameVariant, int>{}, (counts, g) {
      final variant = g.lobbyGame?.variant;

      if (variant != null) counts[variant] = (counts[variant] ?? 0) + 1;

      return counts;
    });

    final present = gameVariantsInPickerOrder.where(counts.containsKey);

    // A chosen variant whose last board has ended is no filter any more: the
    // chip would be gone, leaving an empty grid under no visible choice.
    final isChoiceGone =
        filter.value != null && !counts.containsKey(filter.value);
    final selected = isChoiceGone ? null : filter.value;

    useEffect(() {
      if (isChoiceGone) filter.value = null;

      return null;
    }, [isChoiceGone]);

    final shown = drawable
        .where((g) => selected == null || g.lobbyGame?.variant == selected)
        .take(_maxCards)
        .toList();

    final liveCount = pulse?.boards ?? games.length;
    final isFloor = pulse == null && games.length >= liveSnapshotCap;

    return Padding(
      padding: const EdgeInsets.only(top: 28),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          // `.live-head` is a flex row that wraps at ≤680
          // (`design/homepage.css:704`); `.lc-livelink` carries
          // `margin-left: auto` (`:452`), so on a row that fits the link sits
          // at the right edge. A Wrap cannot express that slack, and a plain
          // Row spent its overflow on the count — the only part with a number
          // in it — so each width gets the shape the CSS gives it.
          AdaptiveWindow(
            at: _wrapBelow,
            narrow: (_) => Wrap(
              crossAxisAlignment: .center,
              spacing: 12,
              runSpacing: 6,
              children: [
                const _LiveDot(),
                _LiveHeading(),
                _LiveCount(
                  isResolving: isResolving,
                  count: liveCount,
                  isFloor: isFloor,
                ),
                const _OpenWatchLink(),
              ],
            ),
            wide: (_) => Row(
              children: [
                const _LiveDot(),
                const SizedBox(width: 12),
                _LiveHeading(),
                const SizedBox(width: 12),
                Flexible(
                  child: _LiveCount(
                    isResolving: isResolving,
                    count: liveCount,
                    isFloor: isFloor,
                  ),
                ),
                const Spacer(),
                const SizedBox(width: 12),
                const _OpenWatchLink(),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              for (final f in <GameVariant?>[null, ...present])
                AppFilterChip(
                  label: _chipLabel(
                    f == null
                        ? context.t.lobby.board.filterAll
                        : f.label(context),
                    // Not a count until the feed has answered: "All 0" before
                    // it has would be the same false "none" the empty line
                    // guards against.
                    liveAsync.hasValue
                        ? (f == null ? drawable.length : counts[f])
                        : null,
                  ),
                  selected: selected == f,
                  icon: _chipIcon(
                    f,
                    selected == f ? Palette.yellow : Palette.inkDim,
                  ),
                  onTap: () => filter.value = f,
                ),
            ],
          ),
          const SizedBox(height: 16),
          // A failed feed was a sentence and nothing to press (EG-772).
          if (isFailed)
            EmptyState(
              title: context.t.home.live.loadError,
              icon: Icons.cloud_off_rounded,
              action: GhostButton(
                onPressed: () => ref.invalidate(liveGamesProvider),
                padding: const EdgeInsets.symmetric(
                  horizontal: 18,
                  vertical: 10,
                ),
                child: Text(context.t.home.live.retry),
              ),
            )
          // The cards' own shape holds the place, so the boards land where the
          // eye already is and the stats below do not jump when they do — a
          // spinner in a gap did both (EG-772).
          else if (isResolving)
            const _LiveGrid(
              children: [
                _LiveCardSkeleton(key: LiveBlock.skeletonCardKey),
                _LiveCardSkeleton(key: LiveBlock.skeletonCardKey),
                _LiveCardSkeleton(key: LiveBlock.skeletonCardKey),
              ],
            )
          else if (shown.isEmpty)
            // Naming the filter, as `design/home-live.jsx:86` does: with a chip
            // on, "no live games right now" reads as the platform being empty
            // rather than the chip being narrow.
            EmptyState.line(
              selected == null
                  ? context.t.home.live.empty
                  : context.t.home.live.emptyFiltered(
                      mode: selected.label(context),
                    ),
            )
          else
            _LiveGrid(
              children: [
                for (final g in shown)
                  LiveGameCard(key: ValueKey(g.id), snapshot: g),
              ],
            ),
        ],
      ),
    );
  }
}

/// The cards' grid, shared by the boards and the placeholders that wait for
/// them, so both stand on the same tracks.
class _LiveGrid extends StatelessWidget {
  const _LiveGrid({required this._children});

  final List<Widget> _children;

  @override
  Widget build(BuildContext context) {
    // 3-up, 2-up, then one — the mockup's ladder, which no single minimum item
    // width can reproduce.
    return SteppedColumns(
      columns: 3,
      narrower: {Breakpoints.tablet: 1, Breakpoints.wide: 2},
      measure: .window,
      spacing: 16,
      runSpacing: 16,
      // `display: grid` (`design/homepage.css:442`) — equal tracks of equal
      // height, whatever each board's own copy measures.
      isStretched: true,
      children: _children,
    );
  }
}

/// A live card before the feed has answered: a board and two lines, with
/// nothing in them.
class _LiveCardSkeleton extends StatelessWidget {
  const _LiveCardSkeleton({super.key});

  @override
  Widget build(BuildContext context) {
    return const SurfaceCard(
      padding: EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,
        spacing: 10,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: SkeletonBone(height: double.infinity),
          ),
          FractionallySizedBox(
            alignment: .centerStart,
            widthFactor: 0.7,
            child: SkeletonBone(height: 11),
          ),
          FractionallySizedBox(
            alignment: .centerStart,
            widthFactor: 0.4,
            child: SkeletonBone(height: 9),
          ),
        ],
      ),
    );
  }
}

/// `.live-head h3`.
class _LiveHeading extends StatelessWidget {
  const _LiveHeading();

  @override
  Widget build(BuildContext context) {
    return Text(
      context.t.home.live.heading,
      style: AppText.h3.sizedAt(context, at: Breakpoints.phone, narrow: 21),
    );
  }
}

/// The platform-wide board count beside the heading.
class _LiveCount extends StatelessWidget {
  const _LiveCount({
    required this._isResolving,
    required this._count,
    required this._isFloor,
  });

  final bool _isResolving;
  final int _count;

  /// Whether [_count] is all the page can see rather than all there is — a
  /// snapshot sitting on its cap, with the pulse frame still in flight.
  final bool _isFloor;

  @override
  Widget build(BuildContext context) {
    final live = context.t.home.live;

    // Nothing live: the empty line under the chips already says so, and
    // "0 games in progress" beside it read as a broken counter (EG-826).
    if (!_isResolving && _count == 0) return const SizedBox.shrink();

    return Text(
      _isResolving
          ? live.loading
          : _isFloor
          ? live.inProgressAtLeast(count: _count)
          : live.inProgress(count: _count),
      style: AppText.caption,
      overflow: TextOverflow.ellipsis,
    );
  }
}

/// `.lc-livelink` — the way out of the six cards this block shows into the hub
/// that shows every board.
class _OpenWatchLink extends StatelessWidget {
  const _OpenWatchLink();

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => const WatchRoute().go(context),
        child: Text(
          context.t.home.live.openWatch,
          style: AppText.captionStrong.copyWith(color: Palette.yellow),
        ),
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  const _LiveDot();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: const BoxDecoration(
        color: Palette.green,
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(color: Color(0x2E38CC5D), blurRadius: 0, spreadRadius: 4),
        ],
      ),
    );
  }
}
