import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/integration/extensions.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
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
    this._accent = Palette.yellow,
  });

  final WatchFilters _filters;
  final int _shownCount;
  final int _totalCount;
  final ValueChanged<GameVariant?> _onVariant;
  final ValueChanged<WatchPool> _onPool;
  final ValueChanged<WatchRating> _onRating;

  /// The hub's chosen accent, worn by the selected segment option.
  final Color _accent;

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
              _VariantFilterChip(
                variant: v,
                allLabel: t.all,
                isSelected: _filters.variant == v,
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
          accent: _accent,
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
          accent: _accent,
        ),
        Text(
          t.showing(shown: _shownCount, total: _totalCount),
          style: AppText.captionFaint,
        ),
      ],
    );
  }
}

/// `.lf-chip` with its mode mark (`design/watch-app.jsx:88`), drawn the way the
/// lobby's chip row draws it: the variant's own glyph, or the grid for "All",
/// tinted like the label beside it.
class _VariantFilterChip extends StatelessWidget {
  const _VariantFilterChip({
    required this._variant,
    required this._allLabel,
    required this._isSelected,
    required this._onTap,
  });

  final GameVariant? _variant;
  final String _allLabel;
  final bool _isSelected;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    final color = _isSelected ? Palette.yellow : Palette.inkDim;
    final variant = _variant;

    return AppFilterChip(
      label: variant?.label(context) ?? _allLabel,
      selected: _isSelected,
      icon: variant == null
          ? Icon(Icons.grid_view_rounded, size: 15, color: color)
          : GameVariantIcon(variant: variant, size: 15, color: color),
      onTap: _onTap,
    );
  }
}

class _Segment<T> extends StatelessWidget {
  const _Segment({
    required this._label,
    required this._value,
    required this._options,
    required this._onChange,
    required this._accent,
  });

  final String _label;
  final T _value;
  final List<(T, String)> _options;
  final ValueChanged<T> _onChange;
  final Color _accent;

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
                  isSelected: value == _value,
                  accent: _accent,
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
    required this._isSelected,
    required this._accent,
    required this._onTap,
  });

  final String _label;
  final bool _isSelected;
  final Color _accent;
  final VoidCallback _onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: _onTap,
      behavior: .opaque,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          // `.wt-seg button.on` (`design/watch.css:26`): the accent at 16%.
          color: _isSelected
              ? _accent.withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: AppRadii.brSm,
        ),
        child: Text(
          _label,
          style: AppText.captionStrong.copyWith(
            fontSize: 12,
            fontWeight: FontWeight.w800,
            color: _isSelected ? _accent : Palette.inkDim,
          ),
        ),
      ),
    );
  }
}
