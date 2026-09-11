/// The digits of a USD amount for the puzzle screens: no cents when the value
/// is whole, two when it is not, and thousands grouped so a leaderboard column
/// stays readable.
///
/// Digits only — the sign is dropped here on purpose and drawn by the widget
/// that owns the figure (`SignedCoinAmount` on the hub, the result card's own
/// glyph), so a caller can never print `−` twice or, worse, not at all.
///
/// Deliberately local rather than reaching into the wallet feature's formatter —
/// that one lives in its presentation layer, which is not a cross-feature
/// surface.
String puzzleAmount(double value) {
  final amount = value.abs();
  final isWhole = amount == amount.roundToDouble();
  final text = isWhole ? amount.round().toString() : amount.toStringAsFixed(2);
  final parts = text.split('.');

  return [_group(parts.first), ...parts.skip(1)].join('.');
}

String _group(String digits) {
  final buffer = StringBuffer();

  for (final (index, char) in digits.split('').indexed) {
    final remaining = digits.length - index;

    buffer.write(char);

    if (remaining > 1 && remaining % 3 == 1) {
      buffer.write(',');
    }
  }

  return buffer.toString();
}
