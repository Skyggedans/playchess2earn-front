import 'package:intl/intl.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';

/// What a figure reads as when the page does not know the number.
///
/// Named rather than typed inline, so that "we have no figure for this" is one
/// greppable decision instead of a dozen copies of a character that is awkward
/// to type. It covers loading and failure alike: both are "the page does not
/// have it", and the alternative — a plausible number from a template — is how
/// the profile header came to claim 4,101 games for every visitor, and the home
/// page to claim a week's winnings for a brand-new account.
const String unknownStat = '—';

/// A coin figure: whole where the amount is whole, two decimals where it is not.
///
/// The mockup writes `124.50` and `18.5`; naive interpolation writes
/// `124.5000000001`, which is what a double round-trip through JSON produces.
String formatCoinAmount(double amount) {
  final magnitude = amount.abs();

  return magnitude == magnitude.roundToDouble()
      ? magnitude.toStringAsFixed(0)
      : magnitude.toStringAsFixed(2);
}

/// [formatCoinAmount] with thousands grouped, and the sign kept.
///
/// For figures big enough to be hard to read ungrouped — a leaderboard's total
/// winnings — where a minus is also real: a catalog row's net can be negative,
/// and dropping the sign the way [formatCoinAmount] does would turn a loss into
/// a win.
String formatCoinAmountGrouped(double amount) {
  final magnitude = amount.abs();
  final pattern = magnitude == magnitude.roundToDouble()
      ? appDecimal()
      : (appDecimal()
          ..minimumFractionDigits = 2
          ..maximumFractionDigits = 2);

  return '${amount < 0 ? '−' : ''}${pattern.format(magnitude)}';
}

/// [formatCoinAmount] with the sign in front, using a real minus rather than a
/// hyphen so it lines up with the digits.
String formatSignedCoinAmount(double amount) =>
    '${amount < 0 ? '−' : '+'}${formatCoinAmount(amount)}';

/// An elapsed span, the way the lobby writes one: `43s`, `8m 43s`, `2h 07m`.
///
/// Shared with the presence label, the your-game strip and the puzzle hub's
/// open seats, so a waiting column, a "seen N ago" and a table's ⏳ cannot
/// round the same duration three different ways.
String fmtWait(int s) {
  if (s < 60) {
    return '${s}s';
  }

  if (s < 3600) {
    return '${s ~/ 60}m ${(s % 60).toString().padLeft(2, '0')}s';
  }

  return '${s ~/ 3600}h ${((s % 3600) ~/ 60).toString().padLeft(2, '0')}m';
}

String formatDurationInHhMm(Duration value) {
  final hh = (value.inHours).toString().padLeft(2, '0');
  final mm = (value.inMinutes % 60).toString().padLeft(2, '0');

  return '$hh:$mm';
}

String formatDurationInHhMmSs(Duration value) {
  final hh = (value.inHours).toString().padLeft(2, '0');
  final mm = (value.inMinutes % 60).toString().padLeft(2, '0');
  final ss = (value.inSeconds % 60).toString().padLeft(2, '0');

  return '$hh:$mm:$ss';
}

String formatDurationInFractionalMins(Duration value) => switch (value) {
  Duration(inMinutes: 0, inSeconds: 15) => '¼',
  Duration(inMinutes: 0, inSeconds: 30) => '½',
  Duration(inMinutes: 0, inSeconds: 45) => '¾',
  Duration(inMinutes: 1, inSeconds: 30) => '1.5',
  _ => value.inMinutes.toString(),
};

/// Basis points as a percentage, without a trailing `.0`: `500` reads as `5`,
/// `250` as `2.5`.
///
/// The wire carries the rate in basis points so a fraction of a percent
/// survives the trip; only the label wants it in the units a player thinks in.
String formatBasisPoints(int bps) {
  final percent = bps / 100;

  return percent == percent.roundToDouble()
      ? percent.toStringAsFixed(0)
      : percent.toStringAsFixed(1);
}

String formatMoneyNoTrailingZeroes(Money value) =>
    value.format(value.decimalPart == BigInt.zero ? '0' : '0.00');

/// A viewer/participant count in the mockups' shorthand: `1843` reads as
/// `1.8k`, `8400` as `8.4k`.
///
/// Not `NumberFormat.compact`: that renders an uppercase `K` and rounds
/// `1000` to `1K`, where the design uses a lowercase `k` throughout and only
/// shortens once a count actually reaches four digits.
String formatCompactCount(int value) {
  if (value < 1000) return '$value';

  final thousands = value / 1000;

  return thousands >= 10
      ? '${thousands.round()}k'
      : '${thousands.toStringAsFixed(1)}k';
}

/// The locale every date and number in the app is written in.
///
/// `DateFormat` with no locale falls back to `Intl.defaultLocale` — whatever
/// was set last, and nobody's choice in particular. Reading it off the app's
/// own language instead means a date follows the language the rest of the
/// page is in (EG-634), the language the player picked rather than the one a
/// translation happens to exist for (EG-804).
///
/// Every locale's date symbols are loaded once in `main()` (and in the test
/// config) by `initializeDateFormatting()` with no argument: a `DateFormat`
/// built for a locale that has not been initialised throws rather than
/// falling back, at the first date on the screen.
String get appDateLocale => activeAppLanguage.code;

/// A grouped decimal [NumberFormat] in the viewer's language: `1,234,567` in
/// English, `1.234.567` in German.
///
/// Built at the call rather than kept in a file-level `final`: one of those is
/// built once, in whichever language was on when it was first read, and does
/// not follow a change of it.
NumberFormat appDecimal() => NumberFormat.decimalPattern(appDateLocale);

/// A [DateFormat] for [pattern], in the viewer's locale.
///
/// The pattern stays at the call site on purpose: several of them are
/// deliberate in a way a shared name would hide — a ledger date is sorted and
/// pasted into a spreadsheet, a chart axis is one letter wide — and reading
/// the pattern beside the thing it draws is how that stays visible. What is
/// shared is only the answer to "in which locale", which is the part that was
/// being left out.
DateFormat appDate(String pattern) => DateFormat(pattern, appDateLocale);

/// The date inside a generated filename: `20261029`.
///
/// Deliberately **not** in the viewer's locale. This goes into a filename, and
/// a locale whose digits are not ASCII — `ar` renders them Eastern Arabic —
/// would put characters in it that a filesystem or a download header has no
/// business carrying. Pinned rather than merely left bare, because bare means
/// `Intl.defaultLocale`, which is exactly the thing that is nobody's choice.
String machineStampDate(DateTime at) => DateFormat('yyyyMMdd', 'en').format(at);

/// One rung of [relativeTimeBucket]'s ladder.
enum RelativeTimeUnit { justNow, minutes, hours, yesterday, days, onDate }

/// A rung and its count — `(.minutes, 5)` is five minutes ago, and
/// `(.onDate, 0)` carries no count because at that distance there is none.
typedef RelativeTime = (RelativeTimeUnit unit, int value);

/// How long ago [at] was, in the coarsest terms that are still useful.
///
/// Arithmetic only, with no words in it: the notification feed and a profile's
/// presence line share this ladder and each says it in its own vocabulary, so
/// the two cannot round the same moment two different ways.
///
/// The rungs get coarser as they get older on purpose. "3 min ago" is useful;
/// "4 days, 2 hours ago" is a surveillance readout, and the honest resolution
/// at that distance is a date.
///
/// Below a day the elapsed duration decides, so something from 23:30 read at
/// half past midnight is an hour ago rather than yesterday — which is what the
/// reader means by it. Past a day the **calendar** decides, so 39 hours back
/// is two days ago even though the duration divides to one. [now] is injectable
/// for the tests; a stamp in the future (a device clock ahead of the server's,
/// or one written between the response and this frame) reads as just now rather
/// than as a negative.
RelativeTime relativeTimeBucket(DateTime at, {DateTime? now}) {
  final asOf = (now ?? DateTime.now()).toLocal();
  final local = at.toLocal();
  final elapsed = asOf.difference(local);

  if (elapsed.inMinutes < 1) return (.justNow, 0);

  if (elapsed.inMinutes < 60) return (.minutes, elapsed.inMinutes);

  if (elapsed.inHours < 24) return (.hours, elapsed.inHours);

  final days = DateTime(
    asOf.year,
    asOf.month,
    asOf.day,
  ).difference(DateTime(local.year, local.month, local.day)).inDays;

  if (days <= 1) return (.yesterday, 1);

  if (days < 7) return (.days, days);

  return (.onDate, 0);
}
