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
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/profile_stats_panel.dart';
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

/// One line on the chart: a mode tab and the weekly series behind it.
typedef _ModeLine = ({
  String name,
  int games,
  bool isPlayed,
  Color color,
  List<int?> series,

  /// The category this tab is drawn from. A tab can cover several clocks — the
  /// non-classic variants do — and this is the most-played of them, the same
  /// one the chart line comes from, so the panel below never speaks for a
  /// different category than the line above it.
  GameVariant? variant,
  GameSpeedClass? speed,
});

/// The windows the range chips offer, in weekly points.
const List<({String key, String label, int points})> _ranges = [
  (key: '30d', label: 'Last 30 days', points: 5),
  (key: '3m', label: 'Last 3 months', points: 13),
  (key: '6m', label: 'Last 6 months', points: 26),
  (key: '1y', label: 'Last year', points: 52),
];

/// Mode-tab order: the four speed buckets, then the non-classic variants.
final List<String> _modeOrder = [
  for (final speed in GameSpeedClass.values) speedModeKey(speed),
  for (final variant in profileVariantModes) variantModeKey(variant),
];

/// Flat 1500 line for an unplayed mode (drawn dashed).
final List<int?> _unplayedSeries = List<int?>.filled(52, 1500);

/// The "Rating" overview card: a range selector, a horizontal strip of
/// game-mode tabs, the rating line chart, a legend, and — behind the "All
/// stats" toggle — the detailed statistics panel for the selected mode.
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
    final range = useState('3m');
    final areStatsShown = useState(true);
    final now = DateTime.now();

    final modes = _realModes(series, now);
    final points = _ranges.firstWhere((r) => r.key == range.value).points;
    final dates = _weeklyDates(points, now);

    List<int?> slice(List<int?> arr) => arr.sublist(arr.length - points);

    final allSeries = modes
        .map(
          (m) => (
            name: m.name,
            color: m.color,
            data: slice(m.series),
            isDashed: !m.isPlayed,
          ),
        )
        .toList();

    final isAll =
        mode.value == allModeKey || !modes.any((m) => m.name == mode.value);

    final selectedMode = isAll
        ? null
        : modes.firstWhere((m) => m.name == mode.value);

    final chartSeries = isAll
        ? allSeries
        : [
            (
              name: selectedMode!.name,
              color: selectedMode.color,
              data: slice(selectedMode.series),
              isDashed: !selectedMode.isPlayed,
            ),
          ];

    final trend = _headlineTrend(modes, rating, points);

    return PfCard(
      isPadded: false,
      titleWidget: _RatingTitle(rating: rating, trend: trend),
      action: _RangeChips(
        selected: range.value,
        onSelect: (r) => range.value = r,
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        children: [
          _ModeTabs(
            modes: modes,
            selected: mode.value,
            overallRating: rating,
            onSelect: (m) => mode.value = m,
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 0, 18, 6),
            child: RatingChart(
              series: chartSeries,
              dates: dates,
              height: isAll ? 230 : 210,
              hasArea: !isAll,
            ),
          ),
          if (isAll) _Legend(modes: modes),
          _StatsToggle(
            isOpen: areStatsShown.value,
            onTap: () => areStatsShown.value = !areStatsShown.value,
          ),
          if (areStatsShown.value)
            ProfileStatsPanel(
              userId: userId,
              modeLabel: isAll
                  ? context.t.user.profile.rating.overall
                  : context.t.user.profile.modes[mode.value] ?? mode.value,
              variant: isAll ? null : selectedMode?.variant,
              speed: isAll ? null : selectedMode?.speed,
            ),
        ],
      ),
    );
  }

  List<String> _weeklyDates(int count, DateTime now) {
    return List.generate(
      count,
      (i) => _format(now.subtract(Duration(days: (count - 1 - i) * 7))),
    );
  }

  String _format(DateTime d) => appDate('MMM d').format(d);
}

/// Aggregates a user's per-(variant, speed) categories into the mode tabs the
/// card shows: classic collapses to its speed bucket, every other variant to
/// itself. Where several categories share a tab the most-played one drives the
/// line; games are summed. Unplayed modes render a flat dashed line.
List<_ModeLine> _realModes(List<UserRatingSeries> series, DateTime now) {
  final byMode = <String, List<UserRatingSeries>>{};

  for (final s in series) {
    final key = s.rating.variant == GameVariant.classic
        ? speedModeKey(s.rating.speed)
        : variantModeKey(s.rating.variant);

    (byMode[key] ??= []).add(s);
  }

  return _modeOrder.map((key) {
    final group = byMode[key] ?? const <UserRatingSeries>[];
    final color = _modeColors[key] ?? Palette.inkFaint;

    if (group.isEmpty) {
      return (
        name: key,
        games: 0,
        isPlayed: false,
        color: color,
        series: _unplayedSeries,
        variant: null,
        speed: null,
      );
    }

    final representative = group.reduce(
      (a, b) => a.rating.gamesCount >= b.rating.gamesCount ? a : b,
    );

    final games = group.fold<int>(0, (sum, s) => sum + s.rating.gamesCount);

    return (
      name: key,
      games: games,
      isPlayed: games > 0,
      color: color,
      series: _weeklySeries(
        representative.history,
        representative.rating.rating,
        now,
      ),
      variant: representative.rating.variant,
      speed: representative.rating.speed,
    );
  }).toList();
}

/// How far the headline [rating] has moved over the last [points] weekly
/// points — the window the chart is showing — or null when there is nothing
/// to say.
///
/// The headline is one category's rating, so the trend is read off that
/// category's line: the most-played tab whose current point is the headline.
/// A headline no tab carries (none played, or a server that derives it some
/// other way) has no line to read a move from, and is shown without one.
int? _headlineTrend(List<_ModeLine> modes, int? rating, int points) {
  if (rating == null) return null;

  final carriers = modes.where((m) => m.isPlayed && m.series.last == rating);

  if (carriers.isEmpty) return null;

  final line = carriers.reduce((a, b) => a.games >= b.games ? a : b);
  final window = line.series.sublist(line.series.length - points);
  final start = window.nonNulls.firstOrNull;

  return start == null ? null : rating - start;
}

/// "Rating 1847 ↑12": the card's title, the headline rating in gold and its
/// move over the chart's window — green up, red down, nothing when flat.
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
            trend > 0 ? '↑$trend' : '↓${-trend}',
            style: figure.copyWith(
              color: trend > 0 ? Palette.green : Palette.red,
            ),
          ),
      ],
    );
  }
}

/// Buckets a category's history into 52 weekly points ending today, carrying
/// the last known rating forward and `null` before the first game. The final
/// point is the authoritative current rating.
List<int?> _weeklySeries(
  List<RatingHistoryPoint> history,
  int current,
  DateTime now,
) {
  final sorted = [...history]..sort((a, b) => a.at.compareTo(b.at));

  return List<int?>.generate(52, (i) {
    if (i == 51) return current;

    final cutoff = now.subtract(Duration(days: (51 - i) * 7));
    final eligible = sorted.where((p) => !p.at.isAfter(cutoff));

    return eligible.isEmpty ? null : eligible.last.rating;
  });
}

class _RangeChips extends StatelessWidget {
  const _RangeChips({required this.selected, required this.onSelect});

  final String selected;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 5,
      runSpacing: 5,
      alignment: .end,
      children: _ranges
          .map(
            (r) => _Chip(
              label: r.label.replaceFirst('Last ', ''),
              isSelected: r.key == selected,
              onTap: () => onSelect(r.key),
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
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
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
          isPlayed: true,
          onTap: () => onSelect(allModeKey),
        ),
        ...modes.map(
          (m) => _ModeTab(
            name: m.name,
            label: modeNames[m.name] ?? m.name,
            rating: '${m.series.last ?? 1500}',
            sub: m.isPlayed
                ? context.t.user.profile.rating.gamesCount(games: m.games)
                : context.t.user.profile.rating.notPlayed,
            color: m.color,
            isSelected: selected == m.name,
            isPlayed: m.isPlayed,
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
    required this.isPlayed,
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
  final bool isPlayed;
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
            Icon(
              gameModeIcon(name),
              size: 21,
              color: isPlayed ? color : Palette.inkFaint,
            ),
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
                      color: isPlayed ? Palette.ink : Palette.inkDim,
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

class _Legend extends StatelessWidget {
  const _Legend({required this.modes});

  final List<_ModeLine> modes;

  @override
  Widget build(BuildContext context) {
    final modeNames = context.t.user.profile.modes;
    final played = modes.where((m) => m.isPlayed).toList();
    final unplayed = modes.where((m) => !m.isPlayed).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          ...played.map(
            (m) => _LegendChip(
              color: m.color,
              label: modeNames[m.name] ?? m.name,
              value: '${m.series.last}',
            ),
          ),
          _LegendChip(
            color: Palette.inkFaint,
            label: context.t.user.profile.rating.notPlayedVariants(
              count: unplayed,
            ),
            value: '1500',
            isDashed: true,
          ),
        ],
      ),
    );
  }
}

class _LegendChip extends StatelessWidget {
  const _LegendChip({
    required this.color,
    required this.label,
    required this.value,
    this.isDashed = false,
  });

  final Color color;
  final String label;
  final String value;
  final bool isDashed;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: const BorderRadius.all(Radius.circular(999)),
        border: Border.all(
          color: Palette.line,
          style: isDashed ? .none : .solid,
        ),
      ),
      child: Row(
        mainAxisSize: .min,
        children: [
          Container(
            width: 14,
            height: 3,
            decoration: BoxDecoration(
              color: color,
              borderRadius: const BorderRadius.all(Radius.circular(3)),
            ),
          ),
          const SizedBox(width: 7),
          Text(label, style: AppText.captionMedium.copyWith(fontSize: 12.5)),
          const SizedBox(width: 7),
          Text(value, style: AppText.captionStrong.copyWith(fontSize: 12.5)),
        ],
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
