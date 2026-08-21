// Formatting shared by the responsible-play card, the deposit dialog and the
// create-game form.

import 'package:intl/intl.dart';

final _amount = NumberFormat('#,##0.##', 'en_US');
final _wholeAmount = NumberFormat('#,##0', 'en_US');

/// A USD cap or usage figure — `$500`, `$1,500`, `$12.50`.
///
/// Whole amounts lose their decimals: the ladder is all round numbers, and
/// `$2,500.00` in a dropdown reads as precision nobody asked for.
String rgAmount(double value) {
  final absolute = value.abs();
  final formatted = absolute == absolute.roundToDouble()
      ? _wholeAmount.format(absolute)
      : _amount.format(absolute);

  return '\$$formatted';
}

/// A signed result — `−$12.50`, `+$8`.
String rgSignedAmount(double value) =>
    '${value < 0 ? '−' : '+'}${rgAmount(value)}';

const _months = [
  'Jan',
  'Feb',
  'Mar',
  'Apr',
  'May',
  'Jun',
  'Jul',
  'Aug',
  'Sep',
  'Oct',
  'Nov',
  'Dec',
];

/// `Jun 14` — or `Jun 14, 14:05` with [withTime], and `Jun 14, 2027` once the
/// date is far enough out that the year stops being obvious.
String rgDate(DateTime at, {bool withTime = false}) {
  final now = DateTime.now();
  final date = '${_months[at.month - 1]} ${at.day}';
  final withYear = at.year == now.year ? date : '$date, ${at.year}';

  if (!withTime) return withYear;

  final hours = at.hour.toString().padLeft(2, '0');
  final minutes = at.minute.toString().padLeft(2, '0');

  return '$withYear at $hours:$minutes';
}

/// How long is left, in the coarsest unit that still says something useful —
/// `6 days`, `5 h 58 m`, `12 m`.
String rgTimeLeft(Duration left) {
  if (left.isNegative) return '0 m';

  if (left.inDays >= 1) {
    return '${left.inDays} ${left.inDays == 1 ? 'day' : 'days'}';
  }

  if (left.inHours >= 1) {
    return '${left.inHours} h ${left.inMinutes.remainder(60)} m';
  }

  return '${left.inMinutes} m';
}

/// How long a session has run — `2 h 04 m`, `45 m`.
String rgElapsed(Duration elapsed) {
  if (elapsed.inHours >= 1) {
    final minutes = elapsed.inMinutes.remainder(60).toString().padLeft(2, '0');

    return '${elapsed.inHours} h $minutes m';
  }

  return '${elapsed.inMinutes} m';
}
