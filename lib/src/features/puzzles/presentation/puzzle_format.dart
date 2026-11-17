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

/// A share of the pot in basis points as the rails print it: `5000` is `50%`,
/// `3333` is `33.3%` — a tenth of a percent at most, rounded half up, and no
/// `.0` on a whole number.
///
/// Rounded in integers so a share never lands on the wrong side of a binary
/// fraction.
String puzzleShare(int bps) {
  final tenths = (bps + 5) ~/ 10;
  final whole = tenths ~/ 10;
  final fraction = tenths % 10;

  return fraction == 0 ? '$whole%' : '$whole.$fraction%';
}

/// A count of puzzles for the hub — solved, all time or this week — grouped by
/// thousands the way the mockup's `toLocaleString()` groups it, so `4,127`
/// reads at a glance beside the money column that already does.
String puzzleCount(int value) => _group('$value');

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
