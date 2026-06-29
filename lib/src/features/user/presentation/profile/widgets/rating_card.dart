import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/profile_demo_data.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/game_players.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/rating_chart.dart';

const String _allMode = 'All';

/// The "Rating" overview card: a range selector, a horizontal strip of
/// game-mode tabs, the rating line chart, a legend, and a collapsible stats
/// summary for the selected mode.
class RatingCard extends HookWidget {
  const RatingCard({super.key, required this.user});

  final ProfileUser user;

  @override
  Widget build(BuildContext context) {
    final mode = useState(_allMode);
    final range = useState('3m');
    final areStatsShown = useState(true);

    final points = ratingRanges.firstWhere((r) => r.key == range.value).points;
    final dates = _weeklyDates(points);

    List<int?> slice(List<int?> arr) => arr.sublist(arr.length - points);

    final allSeries = ratingModes
        .map(
          (m) => (
            name: m.name,
            color: m.color,
            data: slice(m.series),
            isDashed: !m.isPlayed,
          ),
        )
        .toList();

    final isAll = mode.value == _allMode;

    final selectedMode = isAll
        ? null
        : ratingModes.firstWhere((m) => m.name == mode.value);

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
          if (isAll) _Legend(),
          _StatsToggle(
            isOpen: areStatsShown.value,
            onTap: () => areStatsShown.value = !areStatsShown.value,
          ),
          if (areStatsShown.value)
            _StatsPanel(mode: selectedMode, overallRating: user.rating),
        ],
      ),
    );
  }

  List<String> _weeklyDates(int count) {
    final base = DateTime(2026, 6, 10);

    return List.generate(
      count,
      (i) => _format(base.subtract(Duration(days: (count - 1 - i) * 7))),
    );
  }

  String _format(DateTime d) => DateFormat('MMM d').format(d);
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
    required this.selected,
    required this.overallRating,
    required this.onSelect,
  });

  final String selected;
  final int overallRating;
  final ValueChanged<String> onSelect;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: .horizontal,
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 14),
      child: Row(
        children: [
          _ModeTab(
            name: _allMode,
            label: context.t.user.profile.rating.all,
            rating: '$overallRating',
            sub: context.t.user.profile.rating.overview,
            color: Palette.yellow,
            isSelected: selected == _allMode,
            isPlayed: true,
            onTap: () => onSelect(_allMode),
          ),
          ...ratingModes.expand(
            (m) => [
              const SizedBox(width: 6),
              _ModeTab(
                name: m.name,
                label: m.name,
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
  @override
  Widget build(BuildContext context) {
    final played = ratingModes.where((m) => m.isPlayed).toList();
    final unplayed = ratingModes.where((m) => !m.isPlayed).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 14),
      child: Wrap(
        spacing: 6,
        runSpacing: 6,
        children: [
          ...played.map(
            (m) => _LegendChip(
              color: m.color,
              label: m.name,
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
  const _StatsPanel({required this.mode, required this.overallRating});

  final RatingMode? mode;
  final int overallRating;

  @override
  Widget build(BuildContext context) {
    final values = mode?.series.whereType<int>().toList() ?? const <int>[];
    final current = mode?.series.last ?? overallRating;

    final peak = values.isEmpty
        ? current
        : values.reduce((a, b) => a > b ? a : b);

    final low = values.isEmpty
        ? current
        : values.reduce((a, b) => a < b ? a : b);

    final games = mode?.games;
    final t = context.t.user.profile.rating;

    final cells = <(String, String)>[
      (t.current, '$current'),
      (t.peak, '$peak'),
      (t.lowest, '$low'),
      (t.games, games == null ? '—' : '$games'),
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
          Text(
            mode == null ? t.overall : mode!.name,
            style: AppText.bodyStrong,
          ),
          const SizedBox(height: 12),
          Row(
            children: cells.indexed
                .expand(
                  (e) => [
                    if (e.$1 > 0) const SizedBox(width: 10),
                    Expanded(
                      child: _StatTile(label: e.$2.$1, value: e.$2.$2),
                    ),
                  ],
                )
                .toList(),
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
