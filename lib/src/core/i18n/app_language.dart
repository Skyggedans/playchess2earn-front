import 'package:collection/collection.dart';
import 'package:flutter/widgets.dart';

/// A language the site is offered in (EG-804): the ten with the most internet
/// users, English first.
///
/// This, not slang's `AppLocale`, is the list of languages the app supports.
/// `AppLocale` only has a value for a language whose translation files are in
/// the tree, and a language whose files have not landed yet — or are partial —
/// is still offered: its strings fall back to English key by key
/// (`fallback_strategy: base_locale`), while the layout direction, the Material
/// widgets, dates, numbers and the AI coach already follow it.
///
/// [code] is the bare language code everywhere it goes: the translation file
/// suffix (`<feature>_<code>.i18n.json`), the Material locale, `<html lang>`
/// and the `lang` the recap and the coach are asked in. Chinese is Simplified
/// and Portuguese is Brazilian, but neither carries a script or region: one
/// code per language keeps all of them in step.
enum AppLanguage {
  en('English'),
  zh('中文'),
  es('Español'),
  ar('العربية', isRtl: true),
  pt('Português'),
  id('Bahasa Indonesia'),
  fr('Français'),
  ja('日本語'),
  ru('Русский'),
  de('Deutsch');

  const AppLanguage(this.nativeName, {this.isRtl = false});

  /// The language's name in itself — what the picker shows, whatever the
  /// language the site is in at the time.
  final String nativeName;

  /// Written right to left: the whole app is mirrored, the board excepted.
  final bool isRtl;

  /// The bare language code: `en`, `zh`, `pt`.
  String get code => name;

  Locale get locale => Locale(code);

  TextDirection get textDirection => isRtl ? .rtl : .ltr;

  /// The locales the app is built with, for `MaterialApp.supportedLocales`.
  static List<Locale> get supportedLocales =>
      values.map((language) => language.locale).toList();

  /// The language a locale tag is in — `pt-BR`, `zh_Hans_CN`, `EN-us` — or
  /// null for one the site is not offered in. Only the language subtag counts:
  /// a Traditional-Chinese or a European-Portuguese reader gets the one
  /// Chinese or Portuguese the site has.
  static AppLanguage? fromTag(String? tag) {
    final language = tag?.split(RegExp('[-_]')).first.toLowerCase();

    return values.firstWhereOrNull((candidate) => candidate.code == language);
  }

  /// The first of the device's [locales], in its own order of preference,
  /// that the site is offered in — English when none is.
  static AppLanguage fromDeviceLocales(Iterable<Locale> locales) =>
      locales
          .map((locale) => fromTag(locale.languageCode))
          .nonNulls
          .firstOrNull ??
      .en;
}
