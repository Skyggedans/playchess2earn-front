import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:playchess2earn/src/features/sponsor/domain/entities/sponsor.dart';

/// Parses a `#rrggbb` brand accent.
///
/// Anything else returns null rather than a broken colour — a brand kit is
/// stored as text, and a half-parsed hex is a worse header than no accent at
/// all.
Color? parseAccent(String? hex) => parseHexColor(hex);

/// The brand accent, or the house gold when the brand has not chosen one.
Color accentOf(String? hex) => parseAccent(hex) ?? Palette.yellow;

/// Money as the design writes it: `24,500`, `1,500.50` — grouped, and
/// without trailing noise.
///
/// For display only. A text field takes [formatCoinAmount], whose plain digits
/// the field can parse back.
String formatSponsorMoney(double amount) => formatCoinAmountGrouped(amount);

/// The package with [id], or null when there is no id, the list has not
/// loaded, or the list no longer carries it.
///
/// A campaign keeps the id it was opened under for good, while the list is the
/// server's present word — so a miss is a normal answer, not a fault.
SponsorPackage? packageById(List<SponsorPackage>? packages, String? id) =>
    id == null ? null : packages?.where((tier) => tier.id == id).firstOrNull;

/// A click-through rate, given as a fraction, the way the design writes it:
/// `3.1%` for 0.031.
String formatSponsorRate(double fraction) =>
    '${(fraction * 100).toStringAsFixed(1)}%';

/// A count grouped the way [formatSponsorMoney] groups money: `8,420`.
String formatSponsorCount(int count) =>
    NumberFormat.decimalPattern().format(count);

/// `23 min`, `1 h 5 min`, `2 h` — what is left until [endsAt].
///
/// A part-minute rounds up: half a minute left is "1 min", not "0 min". Null
/// once [endsAt] has passed, when there is no time left to print.
String? formatTimeLeft(DateTime endsAt, DateTime now) {
  final left = endsAt.difference(now);

  if (left <= Duration.zero) return null;

  final minutes = (left.inSeconds / 60).ceil();
  final hours = minutes ~/ 60;
  final rest = minutes % 60;

  if (hours == 0) return '$minutes min';

  return rest == 0 ? '$hours h' : '$hours h $rest min';
}

/// `3+0` — the time control, as the lobby writes it.
String formatTimeControl(int baseMs, int incrementMs) {
  final minutes = baseMs ~/ 60000;
  final seconds = incrementMs ~/ 1000;

  return '$minutes+$seconds';
}

/// `March 2024` — month and year, which is all "sponsor since" ever means.
///
/// The month names used to be a const list of English strings, which is the
/// same bug as a `DateFormat` with no locale except that no second locale
/// could ever have reached it (EG-634).
String formatMonthYear(DateTime at) => appDate('MMMM y').format(at.toLocal());

/// `May 31` for this year, `May 31, 2025` for any other.
///
/// The year is dropped rather than shortened: a brand's own events are mostly
/// this year's, and a date that carries one reads as the exception it is. The
/// month names were a const English list until EG-634.
String formatEventDate(DateTime at, DateTime now) {
  final local = at.toLocal();
  final isThisYear = local.year == now.toLocal().year;

  return appDate(isThisYear ? 'MMM d' : 'MMM d, y').format(local);
}
