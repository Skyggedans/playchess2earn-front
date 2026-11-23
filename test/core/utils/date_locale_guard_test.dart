import 'dart:io';
import 'dart:math';

import 'package:flutter_test/flutter_test.dart';

/// Every date the app draws is formatted in the viewer's locale.
///
/// `DateFormat` with no locale falls back to `Intl.defaultLocale`, which is
/// whatever was set last and is nobody's choice in particular. While the app
/// ships one locale that is invisible — the default and the viewer's are the
/// same string — so nothing on screen can catch it. This reads the source
/// instead, and it is the thing that keeps the sweep from rotting back: the
/// day a second locale lands, the months and digits must already follow it
/// (EG-634).
///
/// A site passes by naming [appDateLocale], directly or through `appDate`.
/// `formatters.dart` is where the locale is decided, so it is exempt; so is
/// `machineStampDate`, whose output is a filename and must stay ASCII whatever
/// the viewer reads in.
void main() {
  test('no date is formatted without the app locale', () {
    final offenders = <String>[];

    for (final file in _sources()) {
      // Comments talk about `DateFormat` — this one does — so they are not
      // code and must not be read as a site.
      final source = _code(file.readAsStringSync());

      // Word-bounded: `initializeDateFormatting` is not a site, and
      // `DateFormat` inside a longer name is not one either.
      for (final match in RegExp(r'\bDateFormat\b').allMatches(source)) {
        // The construction runs to the end of its statement; a locale
        // anywhere in it is the locale this format was built with.
        final tail = source.substring(match.start);
        final statement = tail.substring(
          0,
          min(tail.indexOf(';'), tail.length),
        );

        if (!statement.contains('appDateLocale')) {
          final line = '\n'.allMatches(source.substring(0, match.start)).length;

          offenders.add('${_short(file)}:${line + 1}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'These build a DateFormat without the app locale. Use appDate(…), '
          'or pass appDateLocale to the named constructor:\n'
          '${offenders.join('\n')}',
    );
  });

  test('no number is formatted without a locale', () {
    // The same trap for `NumberFormat` (EG-804): a bare one groups digits by
    // `Intl.defaultLocale`, and a file-level one is built once, in whichever
    // language was on when it was first read. `appDecimal()` builds one in
    // the viewer's language at the call; a pinned literal locale is a
    // deliberate choice and passes.
    final offenders = <String>[];
    final construction = RegExp(r'\bNumberFormat\b(\.\w+)?\(([^)]*)\)');

    for (final file in _sources()) {
      final source = _code(file.readAsStringSync());

      for (final match in construction.allMatches(source)) {
        final arguments = match.group(2) ?? '';
        final isLocalised =
            arguments.contains('appDateLocale') ||
            RegExp(r"'[a-z]{2}(_[A-Z]{2})?'").hasMatch(arguments);

        if (!isLocalised) {
          final line = '\n'.allMatches(source.substring(0, match.start)).length;

          offenders.add('${_short(file)}:${line + 1}');
        }
      }
    }

    expect(
      offenders,
      isEmpty,
      reason:
          'These build a NumberFormat without a locale. Use appDecimal(), or '
          'pass appDateLocale:\n${offenders.join('\n')}',
    );
  });
}

/// [source] with its comments blanked, line for line, so that a reported
/// line number still points where it did.
String _code(String source) => source
    .split('\n')
    .map((line) => line.trimLeft().startsWith('//') ? '' : line)
    .join('\n');

/// Every `.dart` under `lib/` that a person wrote, minus the one file that is
/// allowed to know how the locale is chosen.
Iterable<File> _sources() => Directory('lib')
    .listSync(recursive: true)
    .whereType<File>()
    .where((file) => file.path.endsWith('.dart'))
    .where(
      (file) => !RegExp(r'\.(g|freezed|auto_mappr)\.dart$').hasMatch(file.path),
    )
    .where((file) => !file.path.endsWith('core/utils/formatters.dart'));

String _short(File file) => file.path.replaceFirst('lib/src/', '');
