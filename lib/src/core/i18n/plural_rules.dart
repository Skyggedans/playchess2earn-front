import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:slang/slang.dart';

/// The CLDR cardinal plural rule of [language], as a slang resolver (EG-804).
///
/// slang has none for Chinese, Indonesian or Portuguese — it logs an error and
/// guesses English — and its Russian one gives 0 the `other` form where CLDR
/// says `many` ("0 партий", not "0 партии"). These are registered for every
/// language whose translation is in the tree, so a `(param=n)` string picks
/// the form a native reader expects:
///
/// | language       | forms a file gives                        |
/// |----------------|-------------------------------------------|
/// | en, es, de     | one, other                                |
/// | fr, pt         | one (0 and 1), other                      |
/// | ru             | one, few, many, other (fractions)          |
/// | ar             | zero, one, two, few, many, other          |
/// | zh, ja, id     | other                                     |
///
/// Two conventions on top of CLDR, so a file that gives fewer forms still
/// reads: an explicit `zero` always wins at 0, in any language, and a form the
/// file leaves out reads `other`. Integers are what the app counts; a
/// fraction takes `other` everywhere except where CLDR names a form for it.
PluralResolver cardinalResolverFor(AppLanguage language) =>
    (n, {zero, one, two, few, many, other}) {
      final fallback = other ?? '$n';

      if (n == 0 && zero != null) return zero;

      final form = switch (_categoryOf(language, n)) {
        .zero => zero,
        .one => one,
        .two => two,
        .few => few,
        .many => many,
        .other => other,
      };

      return form ?? fallback;
    };

/// Ordinals (`(ordinal)` strings) are not used by the app; every language but
/// English, which slang covers, reads `other`.
PluralResolver ordinalResolverFor(AppLanguage language) =>
    (n, {zero, one, two, few, many, other}) => other ?? '$n';

enum _PluralCategory { zero, one, two, few, many, other }

_PluralCategory _categoryOf(AppLanguage language, num n) {
  final isInteger = n == n.truncate();
  final i = n.abs().truncate();

  return switch (language) {
    .zh || .ja || .id => .other,
    .en || .es || .de => isInteger && i == 1 ? .one : .other,
    .fr || .pt => i == 0 || i == 1 ? .one : .other,
    .ru => isInteger ? _russian(i) : .other,
    .ar => isInteger ? _arabic(i) : .other,
  };
}

_PluralCategory _russian(int i) {
  final mod10 = i % 10;
  final mod100 = i % 100;

  if (mod10 == 1 && mod100 != 11) return .one;

  if (mod10 >= 2 && mod10 <= 4 && (mod100 < 12 || mod100 > 14)) return .few;

  return .many;
}

_PluralCategory _arabic(int i) {
  final mod100 = i % 100;

  return switch (i) {
    0 => .zero,
    1 => .one,
    2 => .two,
    _ when mod100 >= 3 && mod100 <= 10 => .few,
    _ when mod100 >= 11 && mod100 <= 99 => .many,
    _ => .other,
  };
}
