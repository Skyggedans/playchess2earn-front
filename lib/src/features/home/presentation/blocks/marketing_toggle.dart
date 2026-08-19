import 'package:flutter/material.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// Folds the home page's marketing sections away. Sits between the lobby and
/// the live games so the pitch stays one tap from a returning player without
/// standing between them and the board every visit.
class MarketingToggle extends StatelessWidget {
  const MarketingToggle({
    super.key,
    required this._isExpanded,
    required this._onToggle,
  });

  final bool _isExpanded;
  final VoidCallback _onToggle;

  @override
  Widget build(BuildContext context) {
    final marketing = context.t.home.marketing;

    return Padding(
      padding: const EdgeInsets.only(top: 22),
      child: Align(
        alignment: Alignment.center,
        child: GestureDetector(
          onTap: _onToggle,
          behavior: .opaque,
          child: MouseRegion(
            cursor: SystemMouseCursors.click,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
              decoration: BoxDecoration(
                color: Palette.navy2,
                borderRadius: const BorderRadius.all(Radius.circular(999)),
                border: Border.all(color: Palette.line),
              ),
              child: Row(
                mainAxisSize: .min,
                children: [
                  Text(
                    _isExpanded ? marketing.showLess : marketing.showMore,
                    style: AppText.captionStrong,
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    _isExpanded
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    size: 18,
                    color: Palette.inkDim,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
