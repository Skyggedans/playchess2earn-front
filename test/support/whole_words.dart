import 'package:flutter/painting.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';

/// Expects the text [finder] draws to break, if it breaks at all, between
/// words: every word must fit the width the paragraph was given. A word wider
/// than its box is cut wherever the line runs out — "No rec" over "ording"
/// (EG-826) — which no overflow check notices, because nothing overflows.
void expectWholeWords(WidgetTester tester, Finder finder) {
  final paragraph = tester.renderObject<RenderParagraph>(finder);
  final text = paragraph.text.toPlainText();

  for (final word in text.split(RegExp(r'\s+')).where((w) => w.isNotEmpty)) {
    final painter = TextPainter(
      text: TextSpan(text: word, style: paragraph.text.style),
      textDirection: paragraph.textDirection,
      textScaler: paragraph.textScaler,
    )..layout();

    expect(
      painter.width,
      lessThanOrEqualTo(paragraph.size.width + 0.5),
      reason: '"$word" is wider than its box, so it breaks mid-word',
    );

    painter.dispose();
  }
}
