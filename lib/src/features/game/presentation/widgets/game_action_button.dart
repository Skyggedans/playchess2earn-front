import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A full-width pill action on a game card — a gold gradient primary or a ghost
/// (raised panel) secondary, matching the mockup's `.btn` styles.
///
/// Expands, so it belongs in a [Row]: every card that uses it puts its actions
/// side by side at equal width.
class GameActionButton extends StatelessWidget {
  const GameActionButton({
    super.key,
    required this._label,
    required this._icon,
    required this._isPrimary,
    required this._onPressed,
  });

  final String _label;
  final IconData _icon;
  final bool _isPrimary;
  final VoidCallback _onPressed;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Material(
        color: Colors.transparent,
        borderRadius: AppRadii.brMd,
        child: InkWell(
          onTap: _onPressed,
          borderRadius: AppRadii.brMd,
          child: Ink(
            decoration: _isPrimary
                ? const BoxDecoration(
                    gradient: primaryGradient,
                    borderRadius: AppRadii.brMd,
                    boxShadow: primaryShadow,
                  )
                : BoxDecoration(
                    color: Palette.navy3,
                    borderRadius: AppRadii.brMd,
                    border: Border.all(color: Palette.line),
                  ),
            // The button takes its width from the Row it expands into, so the
            // padding only reserves room around the label — a narrow card (the
            // draw offer's 330px) has two of these side by side and the wider
            // inset the result popup once used no longer fits "Accept draw".
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
              child: Row(
                mainAxisAlignment: .center,
                mainAxisSize: .min,
                spacing: 9,
                children: [
                  Icon(
                    _icon,
                    size: 18,
                    color: _isPrimary ? Palette.onPrimary : Palette.ink,
                  ),
                  Flexible(
                    child: Text(
                      _label,
                      maxLines: 1,
                      overflow: .ellipsis,
                      style: AppText.actionStrong.copyWith(
                        color: _isPrimary ? Palette.onPrimary : Palette.ink,
                      ),
                    ),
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
