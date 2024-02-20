import 'package:flutter/material.dart';
import 'package:flutter_gen/gen_l10n/app_localizations.dart';
import 'package:playchess2earn/src/themes/themes.dart';

extension AppThemeExtension on ThemeData {
  AppColorsTheme get appColors => extension<AppColorsTheme>()!;

  AppTextTheme get appText => extension<AppTextTheme>()!;
}

extension ContextExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;

  AppColorsTheme get appColors => Theme.of(this).appColors;

  AppTextTheme get appText => Theme.of(this).appText;
}
