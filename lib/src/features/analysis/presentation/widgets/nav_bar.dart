import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A compact first/prev/next/last move pager. Dumb by design — it just emits
/// callbacks, so any move navigator (live history or post-game analysis) can
/// drive it.
class AnalysisNavBar extends StatelessWidget {
  const AnalysisNavBar({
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
      mainAxisSize: .min,
      spacing: 2,
      children: [
        _NavButton(icon: Icons.first_page, onTap: onFirst),
        _NavButton(icon: Icons.chevron_left, onTap: onPrevious),
        _NavButton(icon: Icons.chevron_right, onTap: onNext),
        _NavButton(icon: Icons.last_page, onTap: onLast),
      ],
    );
  }
}

class _NavButton extends StatelessWidget {
  const _NavButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: AppRadii.brSm,
      hoverColor: Palette.navy3,
      onTap: onTap,
      child: SizedBox(
        width: 26,
        height: 26,
        child: Icon(icon, size: 15, color: Palette.inkDim),
      ),
    );
  }
}
