import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/shared/domain/enums/game_enums.dart';
import 'package:playchess2earn/src/features/user/application/ratings_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user_rating.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/game_mode.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_chart.dart';

/// Colours per mode key, sourced from the demo palette so real and fallback
/// data share the same look.
final Map<String, Color> _modeColors = {
  for (final m in ratingModes) m.name: m.color,
};

/// Mode-tab order: the four speed buckets, then the non-classic variants.
final List<String> _modeOrder = [
  for (final speed in GameSpeedClass.values) speedModeKey(speed),
  for (final variant in profileVariantModes) variantModeKey(variant),
];

/// Flat 1500 line for an unplayed mode (drawn dashed).
final List<int?> _unplayedSeries = List<int?>.filled(52, 1500);

/// Summary figures for the stats panel — current/peak/lowest and the game
/// count (`null` renders as an em dash when there is nothing played).
typedef _RatingStats = ({int current, int peak, int lowest, int? games});

/// The mode-tab key a category belongs to: classic collapses to its speed
/// bucket, every other variant maps to itself.
String _modeKeyForSeries(UserRatingSeries s) =>
    s.rating.variant == GameVariant.classic
    ? speedModeKey(s.rating.speed)
    : variantModeKey(s.rating.variant);

/// Aggregate standing across every played category: the headline (most-played)
/// rating, the all-time peak/lowest and the total games. [fallback] is used
/// when nothing has been played yet.
_RatingStats _overallStats(List<UserRatingSeries> series, int fallback) {
  final played = series.where((s) => s.rating.gamesCount > 0).toList();

  if (played.isEmpty) {
    return (current: fallback, peak: fallback, lowest: fallback, games: null);
  }

  final headline = played
      .reduce((a, b) => a.rating.gamesCount >= b.rating.gamesCount ? a : b)
      .rating
      .rating;

  return (
    current: headline,
    peak: played.map((s) => s.rating.peak).reduce((a, b) => a > b ? a : b),
    lowest: played.map((s) => s.rating.lowest).reduce((a, b) => a < b ? a : b),
    games: played.fold<int>(0, (sum, s) => sum + s.rating.gamesCount),
  );
}

/// Real standing for one mode tab, aggregating the categories it collapses.
_RatingStats _modeStats(List<UserRatingSeries> series, String key) {
  final group = series.where((s) => _modeKeyForSeries(s) == key).toList();

  if (group.isEmpty) {
    return (current: 1500, peak: 1500, lowest: 1500, games: 0);
  }

  final representative = group.reduce(
    (a, b) => a.rating.gamesCount >= b.rating.gamesCount ? a : b,
  );

  return (
    current: representative.rating.rating,
    peak: group.map((s) => s.rating.peak).reduce((a, b) => a > b ? a : b),
    lowest: group.map((s) => s.rating.lowest).reduce((a, b) => a < b ? a : b),
    games: group.fold<int>(0, (sum, s) => sum + s.rating.gamesCount),
  );
}

/// Stats derived from a demo [RatingMode] series (the `userId == null` path).
_RatingStats _demoStats(RatingMode? mode, int overall) {
  final values = mode?.series.whereType<int>().toList() ?? const <int>[];
  final current = mode?.series.last ?? overall;

  return (
    current: current,
    peak: values.isEmpty ? current : values.reduce((a, b) => a > b ? a : b),
    lowest: values.isEmpty ? current : values.reduce((a, b) => a < b ? a : b),
    games: mode?.games,
  );
}

/// The "Rating" overview card: a range selector, a horizontal strip of
/// game-mode tabs, the rating line chart, a legend, and a collapsible stats
/// summary for the selected mode. Renders real per-category ratings when
/// [userId] is known, falling back to demo data otherwise.
class RatingCard extends HookConsumerWidget {
  const RatingCard({super.key, required this.user, required this.userId});

  final ProfileUser user;
  final int? userId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = useState(allModeKey);
    final range = useState('3m');
    final areStatsShown = useState(true);
    final now = DateTime.now();
    final id = userId;

    final series = id == null
        ? null
        : ref.watch(userRatingSeriesProvider(id)).asData?.value;

    final modes = series == null ? ratingModes : _realModes(series, now);
    final points = ratingRanges.firstWhere((r) => r.key == range.value).points;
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

    final stats = series == null
        ? _demoStats(selectedMode, user.rating)
        : isAll
        ? _overallStats(series, user.rating)
        : _modeStats(series, mode.value);

    return PfCard(
      isPadded: false,
      title: context.t.user.profile.rating.title,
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
            overallRating: user.rating,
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
            _StatsPanel(
              title: isAll
                  ? context.t.user.profile.rating.overall
                  : context.t.user.profile.modes[mode.value] ?? mode.value,
              stats: stats,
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

  String _format(DateTime d) => DateFormat('MMM d').format(d);
}

/// Aggregates a user's per-(variant, speed) categories into the mode tabs the
/// card shows: classic collapses to its speed bucket, every other variant to
/// itself. Where several categories share a tab the most-played one drives the
/// line; games are summed. Unplayed modes render a flat dashed line.
List<RatingMode> _realModes(List<UserRatingSeries> series, DateTime now) {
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
    );
  }).toList();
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
      children: ratingRanges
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

  final List<RatingMode> modes;
  final String selected;
  final int overallRating;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    final modeNames = context.t.user.profile.modes;

    return SingleChildScrollView(
      scrollDirection: .horizontal,
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
      child: Row(
        children: [
          _ModeTab(
            name: allModeKey,
            label: modeNames[allModeKey] ?? allModeKey,
            rating: '$overallRating',
            sub: context.t.user.profile.rating.overview,
            color: Palette.yellow,
            isSelected: selected == allModeKey,
            isPlayed: true,
            onTap: () => onSelect(allModeKey),
          ),
          ...modes.expand(
            (m) => [
              const SizedBox(width: 6),
              _ModeTab(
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
            ],
          ),
        ],
      ),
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

  final List<RatingMode> modes;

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

class _StatsPanel extends StatelessWidget {
  const _StatsPanel({required this.title, required this.stats});

  final String title;
  final _RatingStats stats;

  @override
  Widget build(BuildContext context) {
    final t = context.t.user.profile.rating;

    final cells = <(String, String)>[
      (t.current, '${stats.current}'),
      (t.peak, '${stats.peak}'),
      (t.lowest, '${stats.lowest}'),
      (t.games, stats.games == null ? '—' : '${stats.games}'),
    ];

    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
      decoration: const BoxDecoration(
        color: Palette.navy1,
        border: Border(top: BorderSide(color: Palette.line)),
      ),
      child: Column(
        crossAxisAlignment: .start,
        children: [
          Text(title, style: AppText.bodyStrong),
          const SizedBox(height: 12),
          // Four tiles across a phone left every label broken mid-word.
          SteppedColumns(
            columns: 4,
            narrower: {Breakpoints.smallPhone: 2},
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final cell in cells)
                _StatTile(label: cell.$1, value: cell.$2),
            ],
          ),
        ],
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brMd,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Text(label.toUpperCase(), style: AppText.label),
          const SizedBox(height: 6),
          Text(value, style: AppText.display.copyWith(fontSize: 18)),
        ],
      ),
    );
  }
}
