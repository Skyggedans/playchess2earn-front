import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/plural_rules.dart';

/// Which plural form a count picks in each language (EG-804), by the CLDR
/// cardinal rules — so a translator knows which keys a `(param=n)` string
/// needs in their file, and a missing one reads `other` rather than nothing.
///
/// slang ships no rule at all for Chinese, Indonesian or Portuguese, and its
/// Russian one gives 0 the `other` form where CLDR says `many`; these are the
/// app's own, registered for every language that has a translation.
String _form(AppLanguage language, num n) => cardinalResolverFor(language)(
  n,
  one: 'one',
  two: 'two',
  few: 'few',
  many: 'many',
  other: 'other',
);

void main() {
  test('English: one and other', () {
    expect([0, 1, 2, 5].map((n) => _form(.en, n)), [
      'other',
      'one',
      'other',
      'other',
    ]);
  });

  test('Russian: one, few, many — and 0 is many, as CLDR has it', () {
    expect(
      [
        0,
        1,
        2,
        4,
        5,
        11,
        12,
        14,
        21,
        22,
        25,
        101,
        111,
      ].map((n) => _form(.ru, n)),
      [
        'many',
        'one',
        'few',
        'few',
        'many',
        'many',
        'many',
        'many',
        'one',
        'few',
        'many',
        'one',
        'many',
      ],
    );
    expect(_form(.ru, 1.5), 'other');
  });

  test('Arabic: zero, one, two, few, many and other', () {
    // 0 is the zero form, which falls back to other when the file has none.
    expect(
      [0, 1, 2, 3, 10, 11, 99, 100, 102, 103, 111].map((n) => _form(.ar, n)),
      [
        'other',
        'one',
        'two',
        'few',
        'few',
        'many',
        'many',
        'other',
        'other',
        'few',
        'many',
      ],
    );
    expect(cardinalResolverFor(.ar)(0, zero: 'zero', other: 'other'), 'zero');
  });

  test('French and Portuguese: 0 and 1 are both one', () {
    for (final language in [AppLanguage.fr, AppLanguage.pt]) {
      expect([0, 1, 2, 5].map((n) => _form(language, n)), [
        'one',
        'one',
        'other',
        'other',
      ]);
    }
  });

  test('Spanish and German: 1 is one, the rest other', () {
    for (final language in [AppLanguage.es, AppLanguage.de]) {
      expect([0, 1, 2, 5].map((n) => _form(language, n)), [
        'other',
        'one',
        'other',
        'other',
      ]);
    }
  });

  test('Chinese, Japanese and Indonesian: other only', () {
    for (final language in [AppLanguage.zh, AppLanguage.ja, AppLanguage.id]) {
      expect([0, 1, 2, 5, 21].map((n) => _form(language, n)).toSet(), {
        'other',
      });
    }
  });

  test('an explicit zero wins at 0 in every language', () {
    for (final language in AppLanguage.values) {
      expect(
        cardinalResolverFor(language)(0, zero: 'none', other: 'other'),
        'none',
        reason: language.code,
      );
    }
  });

  test('a form the file leaves out reads other', () {
    for (final language in AppLanguage.values) {
      expect(
        cardinalResolverFor(language)(3, other: 'other'),
        'other',
        reason: language.code,
      );
    }
  });
}
