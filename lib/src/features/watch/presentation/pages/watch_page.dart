import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/skeleton_rows.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/application/providers.dart';
import 'package:playchess2earn/src/features/watch/application/watch_tweaks_controller.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_query.dart';
import 'package:playchess2earn/src/features/watch/domain/entities/watch_tweaks.dart';
import 'package:playchess2earn/src/features/watch/domain/featured_pick.dart';
import 'package:playchess2earn/src/features/watch/domain/live_merge.dart';
import 'package:playchess2earn/src/features/watch/domain/watch_filter.dart';
import 'package:playchess2earn/src/features/watch/domain/watch_mode.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/watch/presentation/dialogs/watch_tweaks_dialog.dart';

/// The Watch Hub (`/watch`): every live money game, streamed board-first, fed by
/// the public live-games snapshot. Guests can spectate. Rendered inside the app
/// shell, so it brings no chrome of its own.
class WatchPage extends HookConsumerWidget {
  const WatchPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final filters = useState(watchFiltersNone);
    final pinnedFeatured = useState<String?>(null);
    final liveAsync = ref.watch(liveGamesProvider);
    final pulse = ref.watch(watchPulseProvider).value;
    final tweaks = ref.watch(watchTweaksControllerProvider);
    final all = liveAsync.value ?? const IListConst<GameState>([]);

    final renderable = all.where((g) => g.id != null && g.fen != null).toList();

    final query = WatchQuery(
      variant: filters.value.variant,
      pool: filters.value.pool,
      rating: filters.value.rating,
    );

    // The default view rides the snapshot: already open, no request, and
    // fresher than any page. A filter goes to the server, because the snapshot
    // is a capped top-30 and narrowing it here can only search inside those.
    final listed = query.isDefault
        ? null
        : ref.watch(watchLiveGamesProvider(query)).value;

    // No page yet — or one that failed — falls back to filtering what is on
    // hand rather than showing an empty hub.
    final shown = listed == null
        ? applyWatchFilters(all, filters.value).toList()
        : mergeLive(all, listed);

    final byPool = [...renderable]
      ..sort((a, b) => gamePool(b).compareTo(gamePool(a)));

    final mode = watchModeFor(renderable.length);

    final featuredId = pickFeaturedId(byPool, pinnedFeatured.value);

    final featured = featuredId == null
        ? null
        : byPool.firstWhere((g) => g.id == featuredId);

    // Written back out of build: the pick only moves when the pinned board
    // leaves the feed, and the next frame resolves to the same id.
    useEffect(() {
      pinnedFeatured.value = featuredId;

      return null;
    }, [featuredId]);

    // Only a board actually rendered above the grid is left out of it: in quiet
    // hours the schedule takes the lead instead, and the board it would have
    // featured is one of the two games there are.
    final isLedByFeatured =
        mode == .peak && featured != null && tweaks.hasFeatured;

    final gridGames = shown
        .where((g) => !isLedByFeatured || g.id != featured.id)
        .toList();

    return ColoredBox(
      color: Palette.navy1,
      child: SingleChildScrollView(
        child: PageContent(
          child: Column(
            crossAxisAlignment: .stretch,
            children: [
              WatchHeader(
                // The snapshot is capped at thirty, so it can only say how
                // many boards it is showing — the pulse says how many exist.
                liveCount: pulse?.boards ?? renderable.length,
                watching: pulse?.watching,
                accent: tweaks.accent.color,
                onTweaks: () => showWatchTweaksDialog(context),
              ),
              const SizedBox(height: 22),
              WatchFilterBar(
                filters: filters.value,
                accent: tweaks.accent.color,
                shownCount: shown.length,
                // Of everything live, not of the thirty the snapshot
                // happens to carry — the filters now search past them.
                totalCount: pulse?.boards ?? renderable.length,
                onVariant: (v) => filters.value = (
                  variant: v,
                  pool: filters.value.pool,
                  rating: filters.value.rating,
                ),
                onPool: (p) => filters.value = (
                  variant: filters.value.variant,
                  pool: p,
                  rating: filters.value.rating,
                ),
                onRating: (r) => filters.value = (
                  variant: filters.value.variant,
                  pool: filters.value.pool,
                  rating: r,
                ),
              ),
              const SizedBox(height: 22),
              _WatchBody(
                isLoading: liveAsync.isLoading,
                // Only while nothing is on hand: a feed that drops after it
                // delivered keeps showing the boards it last had.
                hasFailed: liveAsync.hasError && all.isEmpty,
                onRetry: () => ref.invalidate(liveGamesProvider),
                mode: mode,
                liveCount: renderable.length,
                featured: isLedByFeatured ? featured : null,
                gridGames: gridGames,
                tweaks: tweaks,
                hasActiveFilters: filters.value != watchFiltersNone,
                onResetFilters: () => filters.value = watchFiltersNone,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The main + rail layout. Splits into a wide two-column (grid + rail) once
/// there is room, and stacks the rail below on narrow windows.
class _WatchBody extends StatelessWidget {
  const _WatchBody({
    required this._isLoading,
    required this._hasFailed,
    required this._onRetry,
    required this._mode,
    required this._liveCount,
    required this._featured,
    required this._gridGames,
    required this._tweaks,
    required this._hasActiveFilters,
    required this._onResetFilters,
  });

  final bool _isLoading;

  /// The live feed failed with nothing on hand. Its empty list would otherwise
  /// read as zero boards and announce quiet hours that may not exist.
  final bool _hasFailed;
  final VoidCallback _onRetry;
  final WatchMode _mode;
  final int _liveCount;

  /// Null when nothing leads the page above the grid — quiet hours, or the
  /// viewer having turned the featured board off.
  final GameState? _featured;
  final List<GameState> _gridGames;
  final WatchTweaks _tweaks;
  final bool _hasActiveFilters;
  final VoidCallback _onResetFilters;

  @override
  Widget build(BuildContext context) {
    // Nothing has arrived yet: a quiet panel here would announce a lull that
    // may not exist.
    if (_isLoading && _featured == null) return const _Connecting();

    if (_hasFailed) {
      return _FeedError(accent: _tweaks.accent.color, onRetry: _onRetry);
    }

    final main = _MainColumn(
      mode: _mode,
      liveCount: _liveCount,
      featured: _featured,
      gridGames: _gridGames,
      tweaks: _tweaks,
      hasActiveFilters: _hasActiveFilters,
      onResetFilters: _onResetFilters,
    );

    if (!_tweaks.hasRail) return main;

    final rail = WatchRail(accent: _tweaks.accent.color);

    // The mockup keeps the rail beside the boards on a desktop window and
    // drops it underneath below that, where it reflows into two cards abreast.
    return AdaptiveArea(
      at: Breakpoints.desktop,
      narrow: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [main, const SizedBox(height: 22), rail],
      ),
      wide: (_) => Row(
        crossAxisAlignment: .start,
        children: [
          Expanded(child: main),
          const SizedBox(width: 22),
          SizedBox(width: 320, child: rail),
        ],
      ),
    );
  }
}

/// Lead, then grid. Which lead depends on how much is actually live: a
/// featured board in prime time, the schedule when there is barely anything to
/// feature — and in both cases whatever boards there are still render below.
class _MainColumn extends StatelessWidget {
  const _MainColumn({
    required this._mode,
    required this._liveCount,
    required this._featured,
    required this._gridGames,
    required this._tweaks,
    required this._hasActiveFilters,
    required this._onResetFilters,
  });

  final WatchMode _mode;
  final int _liveCount;
  final GameState? _featured;
  final List<GameState> _gridGames;
  final WatchTweaks _tweaks;
  final bool _hasActiveFilters;
  final VoidCallback _onResetFilters;

  @override
  Widget build(BuildContext context) {
    final isFeed = _tweaks.density == .feed;

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        if (_mode == .quiet)
          QuietPanel(liveCount: _liveCount, accent: _tweaks.accent.color)
        else if (_featured != null)
          FeaturedGame(
            key: ValueKey(_featured.id),
            state: _featured,
            accent: _tweaks.accent.color,
          ),
        if (_mode == .quiet || _featured != null) const SizedBox(height: 22),
        if (_gridGames.isEmpty)
          _GridEmpty(
            accent: _tweaks.accent.color,
            // `design/watch-app.jsx:112`: the reset only while a filter is on.
            onReset: _hasActiveFilters ? _onResetFilters : null,
          )
        else
          AdaptiveColumns(
            // `.wt-grid.wide` (`design/watch.css:39`): the feed card is the
            // roomier one, so it takes fewer, wider columns than the grid.
            minItemWidth: isFeed ? 400 : 300,
            maxColumns: isFeed ? 2 : 3,
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final g in _gridGames)
                LiveGameCard(
                  key: ValueKey(g.id),
                  snapshot: g,
                  density: _tweaks.density,
                  accent: _tweaks.accent.color,
                ),
            ],
          ),
      ],
    );
  }
}

/// No boards under the filter row. Blamed on the filters, with the way out,
/// only when one is on: with none, there is nothing to reset and the filters
/// are not why the grid is empty.
class _GridEmpty extends StatelessWidget {
  const _GridEmpty({required this._accent, required this._onReset});

  final Color _accent;

  /// Null when no filter is on.
  final VoidCallback? _onReset;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.grid;
    final onReset = _onReset;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: EmptyState(
        title: onReset == null ? t.idle : t.empty,
        // The container above already supplies the padding.
        padding: EdgeInsets.zero,
        action: onReset == null
            ? null
            : TextButton(
                style: TextButton.styleFrom(
                  foregroundColor: _accent,
                  textStyle: AppText.captionStrong,
                ),
                onPressed: onReset,
                child: Text(t.reset),
              ),
      ),
    );
  }
}

/// The live feed did not answer. Said as a failure, with the way to ask again,
/// rather than as an empty hub.
class _FeedError extends StatelessWidget {
  const _FeedError({required this._accent, required this._onRetry});

  final Color _accent;
  final VoidCallback _onRetry;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.error;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: EmptyState(
        title: t.title,
        subtitle: t.subtitle,
        icon: Icons.wifi_off_rounded,
        // The container above already supplies the padding.
        padding: EdgeInsets.zero,
        action: TextButton(
          style: TextButton.styleFrom(
            foregroundColor: _accent,
            textStyle: AppText.captionStrong,
          ),
          onPressed: _onRetry,
          child: Text(t.retry),
        ),
      ),
    );
  }
}

class _Connecting extends StatelessWidget {
  const _Connecting();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 16),
      child: SkeletonRows(rowCount: 4, rowHeight: 68),
    );
  }
}
