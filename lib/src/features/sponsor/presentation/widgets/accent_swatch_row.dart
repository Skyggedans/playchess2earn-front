import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/sponsor/domain/brand_accents.dart';
import 'package:playchess2earn/src/features/sponsor/presentation/sponsor_format.dart';

/// The design's four accents as a row of swatches, the one in force ringed.
///
/// The row says nothing about where a pick lands — the brand kit, or the
/// create wizard's draft for a credited name — that is the caller's business.
/// It only refuses to pick when told to: a brand the viewer may not edit still
/// shows which accent it wears, dimmed rather than gone.
class AccentSwatchRow extends StatelessWidget {
  const AccentSwatchRow({
    super.key,
    required this.selected,
    required this.onPick,
    this.isEnabled = true,
  });

  /// The `#rrggbb` in force, or null for none. Matched without regard to
  /// case: the kit lowercases on save, a draft may still carry what was typed.
  final String? selected;

  final ValueChanged<String> onPick;
  final bool isEnabled;

  @override
  Widget build(BuildContext context) {
    final current = selected?.toLowerCase();

    return Opacity(
      opacity: isEnabled ? 1 : 0.5,
      child: Row(
        mainAxisSize: .min,
        spacing: 8,
        children: [
          for (final hex in brandAccentPresets)
            _Swatch(
              key: ValueKey(hex),
              hex: hex,
              isSelected: hex == current,
              onTap: isEnabled ? () => onPick(hex) : null,
            ),
        ],
      ),
    );
  }
}

class _Swatch extends StatelessWidget {
  const _Swatch({
    super.key,
    required this.hex,
    required this.isSelected,
    required this.onTap,
  });

  final String hex;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: hex,
      button: true,
      selected: isSelected,
      enabled: onTap != null,
      child: InkWell(
        onTap: onTap,
        borderRadius: AppRadii.brSm,
        child: Container(
          width: 22,
          height: 22,
          decoration: BoxDecoration(
            color: accentOf(hex),
            borderRadius: AppRadii.brSm,
            border: isSelected
                ? Border.all(color: Palette.ink, width: 2)
                : null,
          ),
        ),
      ),
    );
  }
}
