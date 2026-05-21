import 'package:flutter/material.dart';
import 'package:playchess2earn/l10n/app_localizations.dart';
import 'package:playchess2earn/src/core/theme/app_colors_theme.dart';
import 'package:playchess2earn/src/core/theme/app_text_theme.dart';

extension AppThemeExtension on ThemeData {
  AppColorsTheme get appColors => extension<AppColorsTheme>()!;

  AppTextTheme get appText => extension<AppTextTheme>()!;
}

extension ContextExtension on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this)!;

  AppColorsTheme get appColors => Theme.of(this).appColors;

  AppTextTheme get appText => Theme.of(this).appText;
}
