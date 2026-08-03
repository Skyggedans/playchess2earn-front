/// A USD amount for the puzzle screens: no cents when the value is whole, two
/// when it is not, and thousands grouped so a leaderboard column stays readable.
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

/// The same, with an explicit sign — a ledger-style `+`/`−`.
String puzzleSignedAmount(double value) =>
    '${value < 0 ? '−' : '+'}${puzzleAmount(value)}';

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
