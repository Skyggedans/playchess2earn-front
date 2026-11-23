import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/app_language_local_datasource.dart';
import 'package:playchess2earn/src/core/i18n/plural_rules.dart';
import 'package:playchess2earn/src/core/seo/seo_head.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/seo/seo_head_web.dart';

export 'package:playchess2earn/src/core/seo/seo_head.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/seo/seo_head_web.dart'
    show writeDocumentLanguage;

/// The language the app is in now (EG-804) — what [applyAppLanguage] last
/// applied, English until then.
///
/// Global for the same reason slang's own `LocaleSettings` is: a date or a
/// number is formatted in helpers that have no `BuildContext` and no `Ref`
/// (`appDate`, `appDecimal`), and they must follow the language the page is
/// in. Widgets read `appLanguageProvider` instead, which is seeded from this.
AppLanguage get activeAppLanguage => _active;

AppLanguage _active = .en;

/// Where [applyAppLanguage] tells the document its language and direction —
/// `<html lang dir>` on the web, nothing elsewhere. A test swaps it to see what
/// would be written.
@visibleForTesting
void Function(String lang, {required bool isRtl}) documentLanguageWriter =
    writeDocumentLanguage;

/// Puts the app in [language]: its strings, its plural rules, the global the
/// formatters read and the document's `lang` and `dir`.
///
/// The strings are the best translation in the tree — slang's `AppLocale` for
/// the language, or English while its files have not landed — so a language
/// is offered, and its layout direction and formats followed, before a single
/// string of it is translated.
///
/// Awaited, because on the web every language but English is a deferred
/// library slang loads on first use: the strings and the direction change in
/// the same frame only if the caller waits for them.
Future<void> applyAppLanguage(AppLanguage language) async {
  final locale = AppLocaleUtils.parse(language.code);
  final hasTranslation = locale.languageCode == language.code;

  if (hasTranslation && language != .en) {
    await LocaleSettings.setPluralResolver(
      locale: locale,
      cardinalResolver: cardinalResolverFor(language),
      ordinalResolver: ordinalResolverFor(language),
    );
  }

  await LocaleSettings.setLocale(locale);

  _active = language;

  documentLanguageWriter(language.code, isRtl: language.isRtl);
}

/// The language the app opens in: the one the player chose on this device,
/// or — on a first visit — the first of the device's own that the site is
/// offered in, English when none is.
Future<AppLanguage> resolveStartupLanguage({
  List<Locale>? deviceLocales,
  AppLanguageLocalDataSource storage = const AppLanguageLocalDataSource(),
}) async {
  final chosen = await storage.read();

  return chosen ??
      AppLanguage.fromDeviceLocales(
        deviceLocales ?? PlatformDispatcher.instance.locales,
      );
}

/// What `main()` does before the first frame: resolve the startup language
/// and apply it, so the app is never drawn in one language and then another.
Future<void> bootAppLanguage() async {
  await applyAppLanguage(await resolveStartupLanguage());
}
