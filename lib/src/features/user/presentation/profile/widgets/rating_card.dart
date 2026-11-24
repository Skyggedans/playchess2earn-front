import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/core/widgets/empty_state.dart';
import 'package:playchess2earn/src/core/widgets/h_strip.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/application/ratings_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/rating_chart_model.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_stats_panel.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_activity_strip.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_chart.dart';

/// Line colours, keyed off the same enums the mode keys come from — so a new
/// variant is a missing switch arm rather than a silently grey line.
///
/// Built from a fixture list before, which also carried an `Ultrabullet` tab
/// that no [GameSpeedClass] can produce: the tab existed only in the fixture,
/// and it was on screen whenever the real request had not answered.
final Map<String, Color> _modeColors = {
  for (final speed in GameSpeedClass.values)
    speedModeKey(speed): _speedColor(speed),
  for (final variant in profileVariantModes)
    variantModeKey(variant): _variantColor(variant),
};

Color _speedColor(GameSpeedClass speed) => switch (speed) {
  .bullet => Palette.yellow,
  .blitz => Palette.blue,
  .rapid => Palette.green,
  .classical => const Color(0xFFB06EF0),
};

Color _variantColor(GameVariant variant) => switch (variant) {
  .crazyHouse => Palette.red,
  .chess960 => const Color(0xFF3FB9D6),
  .kingOfTheHill => const Color(0xFF4F7DF0),
  .threeCheck => const Color(0xFFD9C33F),
  .antiChess => const Color(0xFF46B889),
  .atomic => const Color(0xFFE08C3A),
  .horde => const Color(0xFFE85D75),
  .racingKings => const Color(0xFF6FC3E8),
  // Collapses into its speed bucket, so it never reaches the tabs as a variant.
  .classic => Palette.yellow,
};

/// A played mode: a tab, and the line it draws.
typedef _ModeLine = ({
  String name,
  int games,
  Color color,
  int current,
  List<RatingHistoryPoint> history,

  /// The category this tab is drawn from. A tab can cover several clocks — the
  /// non-classic variants do — and this is the most-played of them, the same
  /// one the chart line comes from, so the panel below never speaks for a
  /// different category than the line above it.
  GameVariant variant,
  GameSpeedClass speed,
});

/// Mode-tab order: the four speed buckets, then the non-classic variants.
final List<String> _modeOrder = [
  for (final speed in GameSpeedClass.values) speedModeKey(speed),
  for (final variant in profileVariantModes) variantModeKey(variant),
];

/// The "Rating" overview card: a period selector, a strip of the modes the
/// player has played, the rating chart with a point per day of rated games,
/// the strip of games per day beneath it, and — behind the "All stats" toggle
/// — the detailed statistics panel for the selected mode.
class RatingCard extends ConsumerWidget {
  const RatingCard({super.key, required this.rating, required this.userId});

  /// The headline rating, for the "All" tab and the overall stats. Null when
  /// the player has none.
  final int? rating;

  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.user.profile.rating;

    return ref
        .watch(userRatingSeriesProvider(userId))
        .when(
          data: (series) {
            // Every category unplayed used to draw a full year of flat 1500
            // lines under named tabs — a rating history for somebody who has
            // never been rated.
            if (series.every((s) => s.rating.gamesCount == 0)) {
              return PfCard(
                title: t.title,
                child: EmptyState(
                  title: t.empty,
                  subtitle: t.emptySub,
                  icon: Icons.show_chart_rounded,
                  padding: EdgeInsets.zero,
                ),
              );
            }

            return _RatingView(series: series, rating: rating, userId: userId);
          },
          loading: () => PfCard(
            title: t.title,
            child: const SizedBox(
              height: 120,
              child: Center(
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.2,
                    color: Palette.yellow,
                  ),
                ),
              ),
            ),
          ),
          // A chart that would not load is not the same as never having played,
          // and both used to render the same invented year of history.
          error: (_, _) => PfCard(
            title: t.title,
            child: EmptyState(
              title: t.cantLoad,
              subtitle: t.cantLoadSub,
              icon: Icons.cloud_off_rounded,
              action: GhostButton(
                onPressed: () =>
                    ref.invalidate(userRatingSeriesProvider(userId)),
                child: Text(context.t.user.profile.recentGames.retry),
              ),
              padding: EdgeInsets.zero,
            ),
          ),
        );
  }
}

/// The card's body, once there is a series to draw.
///
/// Its own widget because the hooks below cannot live above a `when` whose
/// branches hold different numbers of them.
class _RatingView extends HookConsumerWidget {
  const _RatingView({
    required this.series,
    required this.rating,
    required this.userId,
  });

  final List<UserRatingSeries> series;
  final int? rating;
  final int userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = useState(allModeKey);
    final range = useState(RatingRange.months3);
    final areStatsShown = useState(true);
    final isUnplayedOpen = useState(false);
    final modeNames = context.t.user.profile.modes;

    final played = _playedModes(series);
    final unplayed = _modeOrder
        .where((key) => !played.any((m) => m.name == key))
        .toList();

    final window = RatingWindow.ending(DateTime.now(), range.value);
    final selected = played.where((m) => m.name == mode.value).firstOrNull;
    final isAll = selected == null;
    final shown = isAll ? played : [selected];

    final lines = shown.map((m) {
      final days = ratingDays(m.history, window);

      return (
        name: m.name,
        label: modeNames[m.name] ?? m.name,
        color: m.color,
        baseline: days.baseline,
        points: days.points,
        current: m.current,
      );
    }).toList();

    // A classic tab is one speed; a variant tab spans every clock it was
    // played on, so the strip counts them all, as its games count does.
    final activity = ref.watch(
      profileDailyActivityProvider(
        userId,
        days: range.value.days,
        variant: selected?.variant,
        speed: selected?.variant == .classic ? selected?.speed : null,
      ),
    );

    final headline = isAll ? rating : selected.current;
    final trend = _trend(lines, isAll ? rating : selected.current);

    return PfCard(
      isPadded: false,
      titleWidget: _RatingTitle(rating: headline, trend: trend),
      action: _RangeChips(
        selected: range.value,
        onSelect: (r) => range.value = r,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _ModeTabs(
            modes: played,
            selected: isAll ? allModeKey : selected.name,
            overallRating: rating,
            onSelect: (m) => mode.value = m,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 18),
            child: Column(
              crossAxisAlignment: .stretch,
              children: [
                RatingChart(
                  series: lines,
                  window: window,
                  range: range.value,
                  height: isAll ? 230 : 210,
                  hasArea: !isAll,
                ),
                const SizedBox(height: 8),
                RatingActivityStrip(
                  buckets: activityBuckets(
                    activity.value ?? const [],
                    window,
                    isWeekly: range.value.isWeekly,
                  ),
                  isWeekly: range.value.isWeekly,
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.fromSTEB(18, 12, 18, 14),
            child: Wrap(
              spacing: 14,
              runSpacing: 8,
              crossAxisAlignment: .center,
              children: [
                const ActivityLegend(),
                if (unplayed.isNotEmpty)
                  _UnplayedChip(
                    count: unplayed.length,
                    isOpen: isUnplayedOpen.value,
                    onTap: () => isUnplayedOpen.value = !isUnplayedOpen.value,
                  ),
              ],
            ),
          ),
          if (isUnplayedOpen.value && unplayed.isNotEmpty)
            _UnplayedList(
              names: unplayed.map((key) => modeNames[key] ?? key).toList(),
            ),
          _StatsToggle(
            isOpen: areStatsShown.value,
            onTap: () => areStatsShown.value = !areStatsShown.value,
          ),
          if (areStatsShown.value)
            ProfileStatsPanel(
              userId: userId,
              modeLabel: isAll
                  ? context.t.user.profile.rating.overall
                  : modeNames[selected.name] ?? selected.name,
              variant: selected?.variant,
              speed: selected?.speed,
            ),
        ],
      ),
    );
  }
}

/// The modes the player has games in, in tab order: classic collapses to its
/// speed bucket, every other variant to itself. Where several categories
/// share a tab the most-played one drives the line; games are summed. A mode
/// with no games is no tab at all.
List<_ModeLine> _playedModes(List<UserRatingSeries> series) {
  final byMode = <String, List<UserRatingSeries>>{};

  for (final s in series.where((s) => s.rating.gamesCount > 0)) {
    final key = s.rating.variant == GameVariant.classic
        ? speedModeKey(s.rating.speed)
        : variantModeKey(s.rating.variant);

    (byMode[key] ??= []).add(s);
  }

  return _modeOrder.where(byMode.containsKey).map((key) {
    final group = byMode[key]!;
    final representative = group.reduce(
      (a, b) => a.rating.gamesCount >= b.rating.gamesCount ? a : b,
    );

    return (
      name: key,
      games: group.fold<int>(0, (sum, s) => sum + s.rating.gamesCount),
      color: _modeColors[key] ?? Palette.inkFaint,
      current: representative.rating.rating,
      history: representative.history,
      variant: representative.rating.variant,
      speed: representative.rating.speed,
    );
  }).toList();
}

/// How far [current] moved over the chart's window, read off the line that
/// carries it — for "All", the headline is one category's rating, so the
/// most-played line ending on it — or null when there is nothing to say.
int? _trend(List<ChartSeries> lines, int? current) {
  if (current == null) return null;

  final carriers = lines.where((l) => l.current == current);

  if (carriers.isEmpty) return null;

  final line = carriers.reduce(
    (a, b) => a.points.length >= b.points.length ? a : b,
  );

  return periodChange(
    baseline: line.baseline,
    points: line.points,
    current: current,
  );
}

/// "Rating 1847 ▲12": the card's title, the rating in gold and its move over
/// the chart's period — green up, red down, nothing when flat.
class _RatingTitle extends StatelessWidget {
  const _RatingTitle({required this.rating, required this.trend});

  final int? rating;
  final int? trend;

  @override
  Widget build(BuildContext context) {
    final rating = this.rating;
    final trend = this.trend;
    final figure = AppText.bodyStrong.copyWith(fontSize: 15, fontWeight: .w800);

    return Wrap(
      spacing: 8,
      crossAxisAlignment: .center,
      children: [
        Text(
          context.t.user.profile.rating.title,
          style: AppText.h3.copyWith(fontSize: 17),
        ),
        if (rating != null)
          Text('$rating', style: figure.copyWith(color: Palette.yellow)),
        if (trend != null && trend != 0)
          Text(
            ratingMove(trend),
            style: figure.copyWith(
              color: trend > 0 ? Palette.green : Palette.red,
            ),
          ),
      ],
    );
  }
}

/// The modes nobody has played, folded into one chip rather than a tab and a
/// dashed 1500 line each (EG-812); it opens to name them.
class _UnplayedChip extends StatelessWidget {
  const _UnplayedChip({
    required this.count,
    required this.isOpen,
    required this.onTap,
  });

  final int count;
  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: Palette.navy1,
          borderRadius: AppRadii.brPill,
          border: Border.all(color: Palette.line),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            Flexible(
              child: Text(
                context.t.user.profile.rating.notPlayedChip(n: count),
                overflow: .ellipsis,
                style: AppText.captionMedium.copyWith(fontSize: 12),
              ),
            ),
            const SizedBox(width: 4),
            Icon(
              isOpen ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              size: 16,
              color: Palette.inkDim,
            ),
          ],
        ),
      ),
    );
  }
}

class _UnplayedList extends StatelessWidget {
  const _UnplayedList({required this.names});

  final List<String> names;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(18, 0, 18, 14),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: names
            .map(
              (name) => Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  borderRadius: AppRadii.brPill,
                  border: Border.all(color: Palette.line),
                ),
                child: Text(name, style: AppText.captionFaint),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _RangeChips extends StatelessWidget {
  const _RangeChips({required this.selected, required this.onSelect});

  final RatingRange selected;
  final ValueChanged<RatingRange> onSelect;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.chart;

    return Wrap(
      spacing: 5,
      runSpacing: 5,
      alignment: .end,
      children: RatingRange.values
          .map(
            (r) => _Chip(
              label: switch (r) {
                .days30 => t.range30d,
                .months3 => t.range3m,
                .months6 => t.range6m,
                .year => t.range1y,
              },
              isSelected: r == selected,
              onTap: () => onSelect(r),
            ),
          )
          .toList(),
    );
  }
}

class _Chip extends StatelessWidget {
  const _Chip({
    required this.label,
    required this.isSelected,
    required this.onTap,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill16 : Palette.navy1,
          borderRadius: AppRadii.brSm,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Text(
          label,
          style: AppText.bodyStrong.copyWith(
            fontSize: 12,
            color: isSelected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}

class _ModeTabs extends StatelessWidget {
  const _ModeTabs({
    required this.modes,
    required this.selected,
    required this.overallRating,
    required this.onSelect,
  });

  final List<_ModeLine> modes;
  final String selected;
  final int? overallRating;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final modeNames = context.t.user.profile.modes;

    // "All" leads, so a mode's tab sits one past its place in the list; an
    // unknown selection falls back to it rather than to nothing.
    final index = modes.indexWhere((m) => m.name == selected) + 1;

    return HStrip(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 10),
      spacing: 6,
      selected: index,
      children: [
        _ModeTab(
          name: allModeKey,
          label: modeNames[allModeKey] ?? allModeKey,
          rating: overallRating == null ? unknownStat : '$overallRating',
          sub: context.t.user.profile.rating.overview,
          color: Palette.yellow,
          isSelected: selected == allModeKey,
          onTap: () => onSelect(allModeKey),
        ),
        ...modes.map(
          (m) => _ModeTab(
            name: m.name,
            label: modeNames[m.name] ?? m.name,
            rating: '${m.current}',
            sub: context.t.user.profile.rating.gamesCount(games: m.games),
            color: m.color,
            isSelected: selected == m.name,
            onTap: () => onSelect(m.name),
          ),
        ),
      ],
    );
  }
}

class _ModeTab extends StatelessWidget {
  const _ModeTab({
    required this.name,
    required this.label,
    required this.rating,
    required this.sub,
    required this.color,
    required this.isSelected,
    required this.onTap,
  });

  /// Stable mode key used for the icon and selection (e.g. `All`, `Bullet`).
  final String name;

  /// The text shown on the tab (localized; `name` is an internal identifier).
  final String label;
  final String rating;
  final String sub;
  final Color color;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: isSelected ? Palette.navy3 : null,
          borderRadius: AppRadii.brMd,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Colors.transparent,
          ),
        ),
        child: Column(
          mainAxisSize: .min,
          children: [
            Icon(gameModeIcon(name), size: 21, color: color),
            const SizedBox(height: 4),
            Text(
              label,
              style: AppText.bodyStrong.copyWith(
                fontSize: 12.5,
                color: isSelected ? Palette.ink : Palette.inkDim,
              ),
            ),
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: rating,
                    style: AppText.bodyStrong.copyWith(
                      fontSize: 12,
                      color: Palette.ink,
                    ),
                  ),
                  TextSpan(text: ' · $sub'),
                ],
              ),
              style: AppText.captionFaint.copyWith(color: Palette.inkDim),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatsToggle extends StatelessWidget {
  const _StatsToggle({required this.isOpen, required this.onTap});

  final bool isOpen;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          alignment: .center,
          decoration: BoxDecoration(
            color: Palette.navy3,
            borderRadius: AppRadii.brMd,
            border: Border.all(color: Palette.line),
          ),
          child: Text(
            isOpen
                ? context.t.user.profile.rating.hideStats
                : context.t.user.profile.rating.allStats,
            style: AppText.captionStrong,
          ),
        ),
      ),
    );
  }
}
