import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A table column header that sorts, generic over the caller's sort-key type.
///
/// The arrow is the whole point. An inactive column shows `▲▼` — the design's
/// headers advertise sortability only on hover, which says nothing at all on a
/// touch screen — and the active one shows the direction it is actually in,
/// rather than the design's fixed caret, which cannot tell ascending from
/// descending.
class SortableHeaderLabel<T> extends StatelessWidget {
  const SortableHeaderLabel({
    super.key,
    required this.label,
    required this.field,
    required this.active,
    required this.isAscending,
    required this.onTap,
    this.align = .left,
  });

  final String label;

  /// The key this header sorts by.
  final T field;

  /// The key currently sorting the table.
  final T active;
  final bool isAscending;
  final ValueChanged<T> onTap;
  final TextAlign align;

  @override
  Widget build(BuildContext context) {
    final isActive = field == active;
    final color = isActive ? Palette.yellow : Palette.inkDim;
    final arrow = !isActive ? '▲▼' : (isAscending ? '▲' : '▼');

    return GestureDetector(
      onTap: () => onTap(field),
      behavior: .opaque,
      child: Row(
        mainAxisAlignment: align == .right ? .end : .start,
        mainAxisSize: .min,
        children: [
          // Flexible, because a narrow column does not fit every label plus its
          // arrow: the header was clipping the sort control by a few pixels,
          // which is the half you have to hit to use it.
          Flexible(
            child: Text(
              label.toUpperCase(),
              maxLines: 1,
              overflow: .ellipsis,
              textAlign: align,
              style: AppText.label.copyWith(letterSpacing: .5, color: color),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            arrow,
            style: AppText.captionFaint.copyWith(
              fontSize: 8,
              color: color.withValues(alpha: .7),
            ),
          ),
        ],
      ),
    );
  }
}
