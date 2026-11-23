import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/players/application/providers.dart';
import 'package:playchess2earn/src/features/players/domain/entities/players_filter.dart';
import 'package:playchess2earn/src/features/players/presentation/widgets/players_sort_control.dart';
import 'package:playchess2earn/src/features/shared/domain/country_codes.dart';

/// The left-rail (or bottom-sheet) panel: the board's order first, then the
/// filters — status, rating range, title, time control, stake and country —
/// wired to [playersFilterSelectionProvider].
///
/// The order sits here, above the filters, so everything that shapes the list
/// is in one column and the row above the board is left to the search
/// (EG-791). A filter decides who is on the board; the order decides who is
/// first.
class PlayersFilterRail extends HookConsumerWidget {
  const PlayersFilterRail({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final t = context.t.players.filters;
    final filter = ref.watch(playersFilterSelectionProvider);
    final hasSearch = ref.watch(playersSearchSelectionProvider).isNotEmpty;
    final notifier = ref.read(playersFilterSelectionProvider.notifier);

    // Local range while dragging so the slider is smooth; committed on release.
    final drag = useState<RangeValues?>(null);
    final range =
        drag.value ??
        RangeValues(filter.ratingMin.toDouble(), filter.ratingMax.toDouble());

    // One card, so the rail reads as a panel beside the board rather than
    // loose labels floating on the page background (EG-791).
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 18),
      decoration: BoxDecoration(
        color: Palette.navy2,
        borderRadius: AppRadii.brLg,
        border: Border.all(color: Palette.line),
      ),
      child: Column(
        crossAxisAlignment: .stretch,
        mainAxisSize: .min,

        children: [
          Text(
            t.sortBy.toUpperCase(),
            style: AppText.label.copyWith(
              letterSpacing: .5,
              color: Palette.inkFaint,
            ),
          ),
          const SizedBox(height: 10),
          const PlayersSortControl(),
          const SizedBox(height: 18),
          const Divider(height: 1, color: Palette.line),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: Text(
                  t.title,
                  style: AppText.bodyStrong.copyWith(fontSize: 16),
                ),
              ),
              // The search box is not in this rail, but Reset clears it too, so
              // it has to count towards whether there is anything to reset.
              if (filter.isActive || hasSearch)
                GestureDetector(
                  onTap: notifier.reset,
                  child: Text(
                    t.reset,
                    style: AppText.captionStrong.copyWith(
                      color: Palette.yellow,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 16),
          _Section(
            label: t.status,
            child: _StatusSegment(
              selected: filter.status,
              onChanged: (status) =>
                  notifier.update(filter.copyWith(status: status)),
            ),
          ),
          _Section(
            label: t.rating,
            // Gold numbers on the right of the label, per the design's read-out —
            // the range is the value, not part of the section's name.
            trailing: Text(
              '${range.start.round()} – ${range.end.round()}',
              style: AppText.bodyBold.copyWith(color: Palette.yellow),
            ),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                activeTrackColor: Palette.yellow,
                inactiveTrackColor: Palette.line,
                thumbColor: Palette.yellow,
                overlayColor: Palette.yellowFill16,
                rangeThumbShape: const RoundRangeSliderThumbShape(
                  enabledThumbRadius: 8,
                ),
                trackHeight: 4,
                showValueIndicator: ShowValueIndicator.never,
              ),
              child: RangeSlider(
                values: range,
                min: playersRatingMin.toDouble(),
                max: playersRatingMax.toDouble(),
                divisions: (playersRatingMax - playersRatingMin) ~/ 50,
                onChanged: (values) => drag.value = values,
                onChangeEnd: (values) {
                  drag.value = null;

                  notifier.update(
                    filter.copyWith(
                      ratingMin: values.start.round(),
                      ratingMax: values.end.round(),
                    ),
                  );
                },
              ),
            ),
          ),
          _Section(
            label: t.titleLabel,
            child: _ChipWrap(
              values: playersTitleChips,
              isSelected: filter.titles.contains,
              labelOf: (title) => title.wire,
              onToggle: (title) => notifier.update(
                filter.copyWith(titles: _toggled(filter.titles, title)),
              ),
            ),
          ),
          _Section(
            label: t.timeControl,
            child: _ChipWrap(
              values: PlayerSpeed.values,
              isSelected: filter.speeds.contains,
              labelOf: (speed) => speed.label,
              onToggle: (speed) => notifier.update(
                filter.copyWith(speeds: _toggled(filter.speeds, speed)),
              ),
            ),
          ),
          _Section(
            label: t.stake,
            child: _ChipWrap(
              values: StakeBucket.values,
              isSelected: filter.stakes.contains,
              labelOf: (stake) => stake.label,
              leadingOf: (_) => const Coin(size: 12),
              onToggle: (stake) => notifier.update(
                filter.copyWith(stakes: _toggled(filter.stakes, stake)),
              ),
            ),
          ),
          _Section(
            label: t.country,
            child: _CountryDropdown(
              selected: filter.country,
              onChanged: (code) =>
                  notifier.update(filter.copyWith(country: code)),
            ),
          ),
        ],
      ),
    );
  }

  Set<T> _toggled<T>(Set<T> current, T value) {
    final next = Set<T>.of(current);

    next.contains(value) ? next.remove(value) : next.add(value);

    return next;
  }
}

/// The country filter dropdown — shows the country name, sends its ISO code.
/// [selected] is the current code (empty/null = all countries).
class _CountryDropdown extends StatelessWidget {
  const _CountryDropdown({required this.selected, required this.onChanged});

  final String? selected;

  /// Fires with the ISO code, or an empty string for "All countries".
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.players.filters;
    final countries = context.t.common.countries;
    final selectedName = countries[selected];

    // The domain list is ordered by the English name — re-sort by the localized
    // one so the menu stays alphabetical in every locale.
    final codes = countryCodes.toList()
      ..sort((a, b) => (countries[a] ?? a).compareTo(countries[b] ?? b));

    // A null menu value is swallowed by PopupMenuButton as a "cancel", so "All
    // countries" uses an empty-string sentinel instead.
    return PopupMenuButton<String>(
      tooltip: '',
      position: .under,
      color: Palette.navy3,
      constraints: const BoxConstraints(maxHeight: 340),
      shape: RoundedRectangleBorder(
        borderRadius: AppRadii.brSm,
        side: const BorderSide(color: Palette.line),
      ),
      onSelected: onChanged,
      itemBuilder: (context) => [
        PopupMenuItem(
          value: '',
          child: Text(
            t.countryHint,
            style: AppText.body.copyWith(
              color: selectedName == null ? Palette.yellow : Palette.ink,
            ),
          ),
        ),
        for (final code in codes)
          PopupMenuItem(
            value: code,
            child: Text(
              countries[code] ?? code,
              style: AppText.body.copyWith(
                color: code == selected ? Palette.yellow : Palette.ink,
              ),
            ),
          ),
      ],
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: Palette.navy3,
          borderRadius: AppRadii.brSm,
          border: Border.all(color: Palette.line),
        ),
        child: Row(
          children: [
            Expanded(
              child: Text(
                selectedName ?? t.countryHint,
                overflow: TextOverflow.ellipsis,
                style: AppText.body.copyWith(
                  color: selectedName == null ? Palette.inkFaint : Palette.ink,
                ),
              ),
            ),
            const Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 18,
              color: Palette.inkDim,
            ),
          ],
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({required this.label, required this.child, this.trailing});

  final String label;
  final Widget child;

  /// A value shown opposite the label, for a section whose current setting is a
  /// number rather than a chip.
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18),
      child: Column(
        crossAxisAlignment: .start,
        mainAxisSize: .min,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  label.toUpperCase(),
                  style: AppText.label.copyWith(
                    letterSpacing: .5,
                    color: Palette.inkFaint,
                  ),
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }
}

class _StatusSegment extends StatelessWidget {
  const _StatusSegment({required this.selected, required this.onChanged});

  final PlayerStatusFilter selected;
  final ValueChanged<PlayerStatusFilter> onChanged;

  @override
  Widget build(BuildContext context) {
    final t = context.t.players.filters;

    return Row(
      children: [
        Expanded(
          child: _SegButton(
            label: t.statusAll,
            isSelected: selected == PlayerStatusFilter.all,
            onTap: () => onChanged(PlayerStatusFilter.all),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _SegButton(
            label: t.statusOnline,
            isSelected: selected == PlayerStatusFilter.online,
            dotColor: Palette.green,
            onTap: () => onChanged(PlayerStatusFilter.online),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: _SegButton(
            label: t.statusPlaying,
            isSelected: selected == PlayerStatusFilter.playing,
            dotColor: Palette.yellow,
            onTap: () => onChanged(PlayerStatusFilter.playing),
          ),
        ),
      ],
    );
  }
}

class _SegButton extends StatelessWidget {
  const _SegButton({
    required this.label,
    required this.isSelected,
    required this.onTap,
    this.dotColor,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Color? dotColor;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill16 : Palette.navy3,
          borderRadius: AppRadii.brSm,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: Row(
          mainAxisSize: .min,
          children: [
            if (dotColor != null) ...[
              Container(
                width: 6,
                height: 6,
                decoration: BoxDecoration(color: dotColor, shape: .circle),
              ),
              const SizedBox(width: 6),
            ],
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: AppText.captionStrong.copyWith(
                  color: isSelected ? Palette.yellow : Palette.inkDim,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// A group of toggle chips as one row of equal segments.
///
/// Equal widths rather than a wrap of content-sized chips: a wrap left the
/// groups ragged and orphaned the last chip of four on a line of its own
/// ("50+"), which is most of why the rail looked unfinished (EG-791). Every
/// group here has three or four short values, which fit one row of the rail.
class _ChipWrap<T> extends StatelessWidget {
  const _ChipWrap({
    required this.values,
    required this.isSelected,
    required this.labelOf,
    required this.onToggle,
    this.leadingOf,
  });

  final List<T> values;
  final bool Function(T value) isSelected;
  final String Function(T value) labelOf;
  final Widget Function(T value)? leadingOf;
  final ValueChanged<T> onToggle;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 6,
      children: values
          .map(
            (value) => Expanded(
              child: _Chip(
                label: labelOf(value),
                leading: leadingOf?.call(value),
                isSelected: isSelected(value),
                onTap: () => onToggle(value),
              ),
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
    this.leading,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final Widget? leading;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      // The same 34px box as the status segments, so every group in the
      // rail lines up on one grid.
      child: Container(
        height: 34,
        padding: const EdgeInsets.symmetric(horizontal: 6),
        alignment: .center,
        decoration: BoxDecoration(
          color: isSelected ? Palette.yellowFill16 : Palette.navy3,
          borderRadius: AppRadii.brSm,
          border: Border.all(
            color: isSelected ? Palette.lineStrong : Palette.line,
          ),
        ),
        child: FittedBox(
          fit: .scaleDown,
          child: Row(
            mainAxisSize: .min,
            children: [
              if (leading != null) ...[leading!, const SizedBox(width: 5)],
              Text(
                label,
                style: AppText.captionStrong.copyWith(
                  color: isSelected ? Palette.yellow : Palette.inkDim,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
