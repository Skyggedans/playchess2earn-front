import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Lives left in a mode that ends on misses.
class PuzzleHearts extends StatelessWidget {
  const PuzzleHearts({
    super.key,
    required this._remaining,
    required this._total,
  });

  final int _remaining;
  final int _total;

  @override
  Widget build(BuildContext context) {
    if (_total <= 0) return const SizedBox.shrink();

    return Row(
      mainAxisSize: .min,
      children: [
        for (final index in Iterable<int>.generate(_total))
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Icon(
              index < _remaining ? Icons.favorite : Icons.favorite_border,
              size: 18,
              color: index < _remaining ? Palette.heartPink : Palette.inkFaint,
            ),
          ),
      ],
    );
  }
}
