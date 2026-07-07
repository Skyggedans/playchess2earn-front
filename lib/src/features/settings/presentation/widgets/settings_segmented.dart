import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// An inline segmented control (mockup `.st-seg`): a dark pill group where the
/// selected option gets the raised-surface fill.
class SettingsSegmented<T> extends StatelessWidget {
  const SettingsSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  /// `(value, label)` pairs, in display order.
  final List<(T, String)> options;

  final T selected;
  final ValueChanged<T> onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: Palette.navy1,
        borderRadius: AppRadii.brSm,
        border: Border.all(color: Palette.line),
      ),
      child: Row(
        mainAxisSize: .min,
        children: options
            .map(
              (option) => _SegmentButton(
                label: option.$2,
                isSelected: option.$1 == selected,
                onTap: () => onSelect(option.$1),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _SegmentButton extends StatelessWidget {
  const _SegmentButton({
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
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected ? Palette.navy4 : null,
            borderRadius: const BorderRadius.all(Radius.circular(7)),
          ),
          child: Text(
            label,
            style: AppText.captionStrong.copyWith(
              color: isSelected ? Palette.ink : Palette.inkDim,
            ),
          ),
        ),
      ),
    );
  }
}
