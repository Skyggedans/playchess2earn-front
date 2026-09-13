import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';

/// Parses a `#rrggbb` brand accent.
///
/// Anything else returns null rather than a broken colour — a brand kit is
/// stored as text, and a half-parsed hex is a worse header than no accent at
/// all.
Color? parseAccent(String? hex) => parseHexColor(hex);

/// The brand accent, or the house gold when the brand has not chosen one.
Color accentOf(String? hex) => parseAccent(hex) ?? Palette.yellow;

/// Text that stays readable on [background].
///
/// The design's hero paints dark navy text on a lime block, which works because
/// lime is light. A brand picks its own accent, and a dark one would leave the
/// wordmark unreadable — so the foreground follows the accent's luminance
/// rather than being hardcoded to match one example brand.
Color onAccent(Color background) =>
    background.computeLuminance() > 0.5 ? Palette.navy0 : Palette.ink;

/// The same, softened for secondary copy.
Color onAccentDim(Color background) =>
    onAccent(background).withValues(alpha: 0.75);

/// The readable ink for text painted ON [background]: navy or off-white,
/// whichever contrasts more (WCAG 2 ratio).
///
/// Unlike [onAccent] it decides by contrast, not by a luminance split, so a
/// mid-tone like the house gold gets a dark letter. The split at 0.5 is wrong
/// for anything between roughly 0.17 and 0.5: navy already beats off-white
/// there by a wide margin, and off-white on the house gold is 1.6:1.
Color inkOn(Color background) =>
    _contrastRatio(Palette.navy0, background) >=
        _contrastRatio(Palette.ink, background)
    ? Palette.navy0
    : Palette.ink;

/// WCAG 2 contrast: the lighter luminance over the darker, each lifted by
/// 0.05 so black on black is 1:1 rather than a division by zero.
double _contrastRatio(Color a, Color b) {
  final la = a.computeLuminance();
  final lb = b.computeLuminance();

  return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
}

/// Money without trailing noise: `1500`, not `1500.00`.
///
/// The twin of `formatMoney` in `tournament_format.dart`. Copied rather than
/// imported for the same reason [parseAccent] is.
String formatSponsorMoney(double amount) => amount == amount.roundToDouble()
    ? amount.round().toString()
    : amount.toStringAsFixed(2);

/// `3+0` — the time control, as the lobby writes it.
String formatTimeControl(int baseMs, int incrementMs) {
  final minutes = baseMs ~/ 60000;
  final seconds = incrementMs ~/ 1000;

  return '$minutes+$seconds';
}

/// `March 2024` — month and year, which is all "sponsor since" ever means.
String formatMonthYear(DateTime at) {
  const months = [
    'January',
    'February',
    'March',
    'April',
    'May',
    'June',
    'July',
    'August',
    'September',
    'October',
    'November',
    'December',
  ];

  final local = at.toLocal();

  return '${months[local.month - 1]} ${local.year}';
}

/// `May 31` for this year, `May 31, 2025` for any other.
String formatEventDate(DateTime at, DateTime now) {
  const months = [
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

  final local = at.toLocal();
  final label = '${months[local.month - 1]} ${local.day}';

  return local.year == now.toLocal().year ? label : '$label, ${local.year}';
}
