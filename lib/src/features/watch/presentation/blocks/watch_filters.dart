import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/watch/domain/watch_filter.dart';

/// Variant filter chips; `null` is the leading "All" chip. Mirrors the home
/// live-block subset so the two live surfaces filter the same way.
const _variantFilters = <GameVariant?>[
  null,
  GameVariant.classic,
  GameVariant.crazyHouse,
  GameVariant.chess960,
  GameVariant.kingOfTheHill,
  GameVariant.atomic,
];

/// The Watch hub filter row: variant chips, prize-pool and rating segments, and
/// a running "showing X of Y" count. Purely presentational — the page owns the
/// [filters] state and receives changes through the callbacks.
class WatchFilterBar extends StatelessWidget {
  const WatchFilterBar({
    super.key,
    required this._filters,
    required this._shownCount,
    required this._totalCount,
    required this._onVariant,
    required this._onPool,
    required this._onRating,
  });

  final WatchFilters _filters;
  final int _shownCount;
  final int _totalCount;
  final ValueChanged<GameVariant?> _onVariant;
  final ValueChanged<WatchPool> _onPool;
  final ValueChanged<WatchRating> _onRating;

  @override
  Widget build(BuildContext context) {
    final t = context.t.watch.filters;

    return Wrap(
      spacing: 10,
      runSpacing: 12,
      crossAxisAlignment: .center,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            for (final v in _variantFilters)
              AppFilterChip(
                label: v?.label(context) ?? t.all,
                selected: _filters.variant == v,
                onTap: () => _onVariant(v),
              ),
          ],
        ),
        _Segment<WatchPool>(
          label: t.poolLabel,
          value: _filters.pool,
          options: [
            (WatchPool.any, t.poolAny),
            (WatchPool.small, t.poolSmall),
            (WatchPool.medium, t.poolMedium),
            (WatchPool.large, t.poolLarge),
          ],
          onChange: _onPool,
        ),
        _Segment<WatchRating>(
          label: t.ratingLabel,
          value: _filters.rating,
          options: [
            (WatchRating.any, t.ratingAny),
            (WatchRating.r1300, t.rating1300),
            (WatchRating.r1450, t.rating1450),
          ],
          onChange: _onRating,
        ),
        Text(
          t.showing(shown: _shownCount, total: _totalCount),
          style: AppText.captionFaint,
        ),
      ],
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this._label,
    required this._value,
    required this._options,
    required this._onChange,
  });

  final String _label;
  final T _value;
  final List<(T, String)> _options;
  final ValueChanged<T> _onChange;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: .min,
      children: [
        Text(_label, style: AppText.captionFaint),
        const SizedBox(width: 8),
        DecoratedBox(
          decoration: BoxDecoration(
            color: Palette.navy2,
            borderRadius: AppRadii.brSm,
            border: Border.all(color: Palette.line),
          ),
          child: Row(
            mainAxisSize: .min,
            children: [
              for (final (value, label) in _options)
                _SegmentButton(
                  label: label,
                  selected: value == _value,
                  onTap: () => _onChange(value),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
    required this._label,
    required this._selected,
    required this._onTap,
  });

  final String _label;
  final bool _selected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      behavior: .opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: _selected ? Palette.yellowFill12 : Colors.transparent,
          borderRadius: AppRadii.brSm,
        ),
        child: Text(
          _label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: _selected ? Palette.yellow : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}
