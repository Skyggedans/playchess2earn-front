import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';

/// The one decision every date in the app shares: which locale it is written
/// in (EG-634).
///
/// The app ships `en` alone, so none of this is visible on screen yet — which
/// is exactly why it is asserted here rather than left to the surfaces. What
/// can be checked today is that a locale is *chosen* at all, and that it is
/// the app's own rather than `intl`'s ambient default.
void main() {
  // What `main()` does at startup: intl refuses a locale whose symbols it
  // has not loaded.
  setUpAll(initializeDateFormatting);

  test('a date is built in the app locale, not in intl\'s ambient default', () {
    // The bug this replaced: `DateFormat(pattern)` takes whatever
    // `Intl.defaultLocale` happens to be, which on a fresh isolate is a
    // full `en_US` and not the app's `en`.
    expect(appDateLocale, LocaleSettings.currentLocale.languageCode);
    expect(appDate('MMM d').locale, appDateLocale);
    expect(DateFormat('MMM d').locale, isNot(appDateLocale));
  });

  test('the pattern reaches the formatter unchanged', () {
    // Each site keeps its own pattern; the helper only supplies the locale.
    final at = DateTime(2026, 10, 29, 14, 5);

    expect(appDate('MMM d, yyyy').format(at), 'Oct 29, 2026');
    expect(appDate('MMM d, HH:mm').format(at), 'Oct 29, 14:05');
    expect(appDate('MMM').format(at), 'Oct');
    expect(appDate('yyyy-MM-dd').format(at), '2026-10-29');
  });

  test('a filename stamp is ASCII digits and does not follow the viewer', () {
    // It goes into a filename and a download header. A locale whose digits
    // are not ASCII would put characters there that have no business in one,
    // so this one is pinned rather than localised.
    final stamp = machineStampDate(DateTime(2026, 10, 29));

    expect(stamp, '20261029');
    expect(RegExp(r'^\d{8}$').hasMatch(stamp), isTrue);
  });
}
