import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';

/// The languages the site is offered in (EG-804): the top ten by internet
/// users, English first, each named in itself.
void main() {
  test('offers the ten languages, English first, each in its own name', () {
    expect(AppLanguage.values.map((language) => language.nativeName), [
      'English',
      '中文',
      'Español',
      'العربية',
      'Português',
      'Bahasa Indonesia',
      'Français',
      '日本語',
      'Русский',
      'Deutsch',
    ]);
  });

  test('every code is the bare language code the coach is asked in', () {
    // The recap and coach requests send this code (EG-795), and the
    // translation files are named after it: `<feature>_<code>.i18n.json`.
    expect(AppLanguage.values.map((language) => language.code), [
      'en',
      'zh',
      'es',
      'ar',
      'pt',
      'id',
      'fr',
      'ja',
      'ru',
      'de',
    ]);
  });

  test('Arabic alone is written right to left', () {
    expect(AppLanguage.values.where((language) => language.isRtl), [
      AppLanguage.ar,
    ]);
    expect(AppLanguage.ar.textDirection, TextDirection.rtl);
    expect(AppLanguage.en.textDirection, TextDirection.ltr);
  });

  test('the Material locales are the ten bare language codes', () {
    expect(
      AppLanguage.supportedLocales,
      AppLanguage.values.map((language) => Locale(language.code)).toList(),
    );
  });

  group('a locale tag', () {
    for (final (tag, language) in [
      ('en', AppLanguage.en),
      ('en-US', AppLanguage.en),
      ('EN_gb', AppLanguage.en),
      ('pt-BR', AppLanguage.pt),
      ('pt_PT', AppLanguage.pt),
      ('zh-Hans', AppLanguage.zh),
      ('zh-Hans-CN', AppLanguage.zh),
      ('zh_TW', AppLanguage.zh),
      ('ar-EG', AppLanguage.ar),
      ('id-ID', AppLanguage.id),
      ('ja', AppLanguage.ja),
      ('ru-RU', AppLanguage.ru),
      ('de-AT', AppLanguage.de),
    ]) {
      test('$tag reads as ${language.code}', () {
        expect(AppLanguage.fromTag(tag), language);
      });
    }

    for (final tag in ['ko', 'hi-IN', '', 'english', null]) {
      test('${tag ?? 'null'} is not one we offer', () {
        expect(AppLanguage.fromTag(tag), isNull);
      });
    }
  });

  group('the device locales', () {
    test('take the first language we offer, in the order given', () {
      expect(
        AppLanguage.fromDeviceLocales(const [
          Locale('ko', 'KR'),
          Locale('ru', 'RU'),
          Locale('en', 'US'),
        ]),
        AppLanguage.ru,
      );
    });

    test('fall back to English when none is offered', () {
      expect(
        AppLanguage.fromDeviceLocales(const [Locale('ko'), Locale('hi')]),
        AppLanguage.en,
      );
      expect(AppLanguage.fromDeviceLocales(const []), AppLanguage.en);
    });
  });
}
