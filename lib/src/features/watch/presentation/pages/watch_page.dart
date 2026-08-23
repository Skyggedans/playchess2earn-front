import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/adaptive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/watch/domain/featured_pick.dart';
import 'package:playchess2earn/src/features/watch/domain/watch_filter.dart';
import 'package:playchess2earn/src/features/watch/presentation/blocks/blocks.dart';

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
    final all = liveAsync.value ?? const IListConst<GameState>([]);

    final renderable = all.where((g) => g.id != null && g.fen != null).toList();

    final shown = applyWatchFilters(all, filters.value).toList();

    final byPool = [...renderable]
      ..sort((a, b) => gamePool(b).compareTo(gamePool(a)));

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

    final gridGames = shown.where((g) => g.id != featured?.id).toList();

    final topPools = byPool.take(5).toList();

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
                  WatchHeader(
                    // The snapshot is capped at thirty, so it can only say how
                    // many boards it is showing — the pulse says how many exist.
                    liveCount: pulse?.boards ?? renderable.length,
                    watching: pulse?.watching,
                  ),
                  const SizedBox(height: 22),
                  WatchFilterBar(
                    filters: filters.value,
                    shownCount: shown.length,
                    totalCount: renderable.length,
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
                    featured: featured,
                    gridGames: gridGames,
                    topPools: topPools,
                    onResetFilters: () => filters.value = watchFiltersNone,
                  ),
                ],
              ),
            ),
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
    required this._featured,
    required this._gridGames,
    required this._topPools,
    required this._onResetFilters,
  });

  final bool _isLoading;
  final GameState? _featured;
  final List<GameState> _gridGames;
  final List<GameState> _topPools;
  final VoidCallback _onResetFilters;

  @override
  Widget build(BuildContext context) {
    if (_featured == null) {
      return _isLoading ? const _Connecting() : const _QuietState();
    }

    final main = _MainColumn(
      featured: _featured,
      gridGames: _gridGames,
      onResetFilters: _onResetFilters,
    );

    final rail = WatchRail(games: _topPools);

    return Adaptive(
      compact: (_) => Column(
        crossAxisAlignment: .stretch,
        children: [main, const SizedBox(height: 22), rail],
      ),
      large: (_) => Row(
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

class _MainColumn extends StatelessWidget {
  const _MainColumn({
    required this._featured,
    required this._gridGames,
    required this._onResetFilters,
  });

  final GameState _featured;
  final List<GameState> _gridGames;
  final VoidCallback _onResetFilters;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: .stretch,
      children: [
        FeaturedGame(key: ValueKey(_featured.id), state: _featured),
        const SizedBox(height: 22),
        if (_gridGames.isEmpty)
          _GridEmpty(onReset: _onResetFilters)
        else
          AdaptiveColumns(
            minItemWidth: 300,
            maxColumns: 3,
            spacing: 16,
            runSpacing: 16,
            children: [
              for (final g in _gridGames)
                LiveGameCard(key: ValueKey(g.id), snapshot: g, density: .grid),
            ],
          ),
      ],
    );
  }
}

class _GridEmpty extends StatelessWidget {
  const _GridEmpty({required this._onReset});

  final VoidCallback _onReset;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.grid;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 44, horizontal: 24),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        mainAxisSize: .min,
        children: [
          Text(t.empty, textAlign: TextAlign.center, style: AppText.caption),
          const SizedBox(height: 12),
          GestureDetector(
            onTap: _onReset,
            child: Text(
              t.reset,
              style: AppText.captionStrong.copyWith(color: Palette.yellow),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuietState extends StatelessWidget {
  const _QuietState();

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.quiet;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 56, horizontal: 24),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brXl,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        mainAxisSize: .min,
        children: [
          const Icon(Icons.schedule, size: 30, color: Palette.yellow),
          const SizedBox(height: 16),
          Text(t.title, textAlign: TextAlign.center, style: AppText.h3),
          const SizedBox(height: 10),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Text(
              t.body,
              textAlign: TextAlign.center,
              style: AppText.bodyDim.copyWith(height: 1.6),
            ),
          ),
        ],
      ),
    );
  }
}

class _Connecting extends StatelessWidget {
  const _Connecting();

  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(vertical: 72),
      child: Center(
        child: SizedBox(
          width: 26,
          height: 26,
          child: CircularProgressIndicator(strokeWidth: 2.4),
        ),
      ),
    );
  }
}
