import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A consent checkbox row (mockup `.chk`): the whole row toggles the box, which
/// fills gold when checked. Used for the sign-up Terms / 18+ gates.
class ConsentCheckbox extends StatelessWidget {
  const ConsentCheckbox({
    super.key,
    required this.label,
    required this.isChecked,
    required this.onChanged,
  });

  final String label;
  final bool isChecked;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: () => onChanged(!isChecked),
        behavior: .opaque,
        child: Row(
          crossAxisAlignment: .start,
          children: [
            Container(
              width: 18,
              height: 18,
              margin: const EdgeInsets.only(top: 1),
              alignment: .center,
              decoration: BoxDecoration(
                color: isChecked
                    ? Palette.yellow
                    : Palette.navy0.withValues(alpha: .55),
                borderRadius: const BorderRadius.all(Radius.circular(5)),
                border: Border.all(
                  color: isChecked ? Palette.yellow : Palette.lineStrong,
                ),
              ),
              child: Icon(
                Icons.check,
                size: 11,
                color: isChecked ? Palette.onPrimary : Colors.transparent,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                label,
                style: AppText.caption.copyWith(
                  fontSize: 13.5,
                  height: 1.45,
                  color: Palette.inkDim,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
