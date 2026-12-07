import 'package:flutter/material.dart';

/// Text that wraps only between words.
///
/// A paragraph breaks a word in two only when that word alone is wider than
/// the line, which is what a variant name did in the create form's narrow
/// "Game type" column ("Классически / е шахматы", EG-886). Here the widest word
/// is measured first, and when it does not fit the whole text is set just
/// small enough that it does — so the name still wraps, but between words.
///
/// It measures its own width, so it must not sit under an `IntrinsicHeight` or
/// an `IntrinsicWidth`.
class WholeWordsText extends StatelessWidget {
  const WholeWordsText(this._text, {super.key, required this._style});

  final String _text;
  final TextStyle _style;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          Text(_text, style: _fitted(context, constraints.maxWidth)),
    );
  }

  TextStyle _fitted(BuildContext context, double maxWidth) {
    final style = DefaultTextStyle.of(context).style.merge(_style);
    final fontSize = style.fontSize;

    if (!maxWidth.isFinite || fontSize == null) return _style;

    final textDirection = Directionality.of(context);
    final textScaler = MediaQuery.maybeTextScalerOf(context) ?? .noScaling;

    final widest = _text
        .split(RegExp(r'\s+'))
        .where((word) => word.isNotEmpty)
        .map((word) {
          final painter = TextPainter(
            text: TextSpan(text: word, style: style),
            textDirection: textDirection,
            textScaler: textScaler,
          )..layout();

          final width = painter.width;

          painter.dispose();

          return width;
        })
        .fold(0.0, (widest, width) => width > widest ? width : widest);

    if (widest <= maxWidth) return _style;

    // A hair under the exact ratio, so rounding never leaves the word a
    // fraction of a pixel too wide and broken after all.
    return _style.copyWith(fontSize: fontSize * maxWidth / widest * .98);
  }
}
