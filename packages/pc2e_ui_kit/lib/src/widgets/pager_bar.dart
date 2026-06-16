import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';

/// A first/prev/next/last pager control. (Formerly `NavigationBar` — renamed to
/// avoid clashing with Flutter's Material `NavigationBar`.)
class PagerBar extends StatelessWidget {
  const PagerBar({
    super.key,
    required this._onFirst,
    required this._onPrevious,
    required this._onNext,
    required this._onLast,
  });

  final VoidCallback _onFirst;
  final VoidCallback _onPrevious;
  final VoidCallback _onNext;
  final VoidCallback _onLast;

  @override
  Widget build(BuildContext context) {
    return Row(
      spacing: 10,
      children: [
        IconButton(
          onPressed: _onFirst,
          icon: const Icon(Boxicons.bx_chevrons_left),
        ),
        IconButton(
          onPressed: _onPrevious,
          icon: const Icon(Boxicons.bx_chevron_left),
        ),
        IconButton(
          onPressed: _onNext,
          icon: const Icon(Boxicons.bx_chevron_right),
        ),
        IconButton(
          onPressed: _onLast,
          icon: const Icon(Boxicons.bx_chevrons_right),
        ),
      ],
    );
  }
}
