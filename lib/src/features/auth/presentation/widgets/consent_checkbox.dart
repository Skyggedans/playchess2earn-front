import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// A consent checkbox row (mockup `.chk`): the whole row toggles the box, which
/// fills gold when checked. Used for the sign-up Terms / 18+ gates.
///
/// [ConsentCheckbox.rich] takes a label with links in it. A span carrying its
/// own recognizer wins the tap over the row, so following a link reads the
/// document without ticking the box; the rest of the line still ticks it.
class ConsentCheckbox extends StatelessWidget {
  const ConsentCheckbox({
    super.key,
    required String this.label,
    required this.isChecked,
    required this.onChanged,
  }) : richLabel = null;

  const ConsentCheckbox.rich({
    super.key,
    required InlineSpan this.richLabel,
    required this.isChecked,
    required this.onChanged,
  }) : label = null;

  /// How a link inside a [richLabel] is drawn: the label's own type, brighter
  /// and underlined.
  static final TextStyle linkStyle = _labelStyle.copyWith(
    color: Palette.ink,
    decoration: .underline,
    decorationColor: Palette.lineStrong,
  );

  static final TextStyle _labelStyle = AppText.caption.copyWith(
    fontSize: 13.5,
    height: 1.45,
    color: Palette.inkDim,
  );

  final String? label;
  final InlineSpan? richLabel;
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
              child: Text.rich(
                richLabel ?? TextSpan(text: label),
                style: _labelStyle,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
