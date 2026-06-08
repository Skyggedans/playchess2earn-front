import 'package:boxicons/boxicons.dart';
import 'package:flutter/material.dart';
import 'package:pc2e_ui_kit/src/widgets/spacers.dart';

/// A first/prev/next/last pager control. (Formerly `NavigationBar` — renamed to
/// avoid clashing with Flutter's Material `NavigationBar`.)
class PagerBar extends StatelessWidget {
  const PagerBar({
    super.key,
    required this.onFirst,
    required this.onPrevious,
    required this.onNext,
    required this.onLast,
  });

  final VoidCallback onFirst;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onLast;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          onPressed: onFirst,
          icon: const Icon(Boxicons.bx_chevrons_left),
        ),
        const Spacer10(),
        IconButton(
          onPressed: onPrevious,
          icon: const Icon(Boxicons.bx_chevron_left),
        ),
        const Spacer10(),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Boxicons.bx_chevron_right),
        ),
        const Spacer10(),
        IconButton(
          onPressed: onLast,
          icon: const Icon(Boxicons.bx_chevrons_right),
        ),
      ],
    );
  }
}
