import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/theme/layout.dart';

/// The centered content column every top-level page sits in.
///
/// Each page used to carry its own `Center > ConstrainedBox > Padding` copy,
/// which is how the gutter came to be a constant nobody could make responsive
/// without touching eighteen files.
///
/// The padding sits *outside* the cap on purpose. That is what makes a maximised
/// window land on the handoff frame's 48px gutter without a third breakpoint:
/// at 1440 the 22px inset leaves 1396, the cap takes 1344, and [Center] splits
/// the remaining 52 — 22 + 26 = 48. Below the cap the padding is the whole
/// inset, so a 390 phone gets exactly the frame's 16.
class PageContent extends StatelessWidget {
  const PageContent({
    super.key,
    required this._child,
    this._top = 24,
    this._bottom = AppLayout.contentBottomPadding,
    this._maxWidth = AppLayout.contentMaxWidth,
    this._sidePadding,
  });

  final Widget _child;
  final double _top;
  final double _bottom;
  final double _maxWidth;

  /// Overrides the window-derived gutter. Only for a page that runs its own
  /// width ladder (the game board's tablet tier), never to hand-tune a screen.
  final double? _sidePadding;

  @override
  Widget build(BuildContext context) {
    final side =
        _sidePadding ??
        AppLayout.sidePaddingFor(MediaQuery.sizeOf(context).width);

    return Padding(
      padding: EdgeInsets.fromLTRB(side, _top, side, _bottom),
      child: Center(
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: _maxWidth),
          child: _child,
        ),
      ),
    );
  }
}
