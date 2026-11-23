import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/utils/formatters.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Which language the site opens in, and what a choice of one changes
/// (EG-804): the device's on a first visit, the player's own after that.
void main() {
  final written = <(String, bool)>[];

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    written.clear();
    documentLanguageWriter = (lang, {required isRtl}) =>
        written.add((lang, isRtl));
  });

  tearDown(() async {
    await applyAppLanguage(.en);
    documentLanguageWriter = writeDocumentLanguage;
  });

  group('on startup', () {
    test(
      'a first visit opens in the device language when we offer it',
      () async {
        expect(
          await resolveStartupLanguage(
            deviceLocales: const [Locale('fr', 'CA'), Locale('en')],
          ),
          AppLanguage.fr,
        );
      },
    );

    test('a first visit opens in English when the device language is not '
        'one we offer', () async {
      expect(
        await resolveStartupLanguage(deviceLocales: const [Locale('ko')]),
        AppLanguage.en,
      );
    });

    test('a language the player chose wins over the device', () async {
      SharedPreferences.setMockInitialValues({'app_language': 'ja'});

      expect(
        await resolveStartupLanguage(deviceLocales: const [Locale('fr')]),
        AppLanguage.ja,
      );
    });

    test(
      'a stored value we no longer offer falls back to the device',
      () async {
        SharedPreferences.setMockInitialValues({'app_language': 'klingon'});

        expect(
          await resolveStartupLanguage(deviceLocales: const [Locale('de')]),
          AppLanguage.de,
        );
      },
    );
  });

  group('applying a language', () {
    test('dates follow it', () async {
      await applyAppLanguage(.ru);

      expect(activeAppLanguage, AppLanguage.ru);
      expect(appDateLocale, 'ru');
      expect(appDate('LLLL').format(DateTime(2026, 11)), 'ноябрь');
    });

    test('numbers follow it', () async {
      await applyAppLanguage(.de);

      expect(appDecimal().format(1234567), '1.234.567');

      await applyAppLanguage(.en);

      expect(appDecimal().format(1234567), '1,234,567');
    });

    test('the strings fall back to English for a language with no '
        'translation yet', () async {
      // Only the English files are in this tree; a language whose files have
      // not landed must not break the app — it reads English.
      await applyAppLanguage(.ar);

      expect(LocaleSettings.currentLocale, AppLocaleUtils.parse('ar'));
      expect(activeAppLanguage, AppLanguage.ar);
    });

    test('the document says which language and direction it is in', () async {
      await applyAppLanguage(.ar);
      await applyAppLanguage(.pt);

      expect(written, [('ar', true), ('pt', false)]);
    });
  });

  group('the language provider', () {
    test('starts at the language applied on startup', () async {
      await applyAppLanguage(.es);

      final container = ProviderContainer();

      addTearDown(container.dispose);

      expect(container.read(appLanguageProvider), AppLanguage.es);
    });

    test('a choice applies at once and is remembered on this device', () async {
      final container = ProviderContainer();

      addTearDown(container.dispose);

      await container.read(appLanguageProvider.notifier).select(.ar);

      expect(container.read(appLanguageProvider), AppLanguage.ar);
      expect(activeAppLanguage, AppLanguage.ar);

      final prefs = await SharedPreferences.getInstance();

      expect(prefs.getString('app_language'), 'ar');
      expect(
        await resolveStartupLanguage(deviceLocales: const [Locale('en')]),
        AppLanguage.ar,
      );
    });
  });
}
