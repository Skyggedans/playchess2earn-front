import 'package:flutter/material.dart';
import 'package:playchess2earn/src/utils/colors.dart';

class AppColorsExtension extends ThemeExtension<AppColorsExtension> {
  AppColorsExtension({
    required this.activeToggleColor,
    required this.backgroundSwatch,
    required this.columnTitleColor,
    required this.evenRowColor,
    required this.evenRowVariantColor,
    required this.oddRowColor,
    required this.oddRowVariantColor,
    required this.okColor,
    required this.primarySwatch,
    required this.toggleColor,
    required this.warningColor,
  });

  final Color activeToggleColor;
  final Color columnTitleColor;
  final Color evenRowColor;
  final Color evenRowVariantColor;
  final Color oddRowColor;
  final Color oddRowVariantColor;
  final Color okColor;
  final Color toggleColor;
  final Color warningColor;
  final MaterialColor backgroundSwatch;
  final MaterialColor primarySwatch;

  @override
  ThemeExtension<AppColorsExtension> copyWith({
    Color? activeToggleColor,
    Color? columnTitleColor,
    Color? evenRowColor,
    Color? evenRowVariantColor,
    Color? okColor,
    Color? oddRowColor,
    Color? oddRowVariantColor,
    Color? toggleColor,
    Color? warningColor,
    MaterialColor? backgroundSwatch,
    MaterialColor? primarySwatch,
  }) {
    return AppColorsExtension(
      activeToggleColor: activeToggleColor ?? this.activeToggleColor,
      backgroundSwatch: backgroundSwatch ?? this.backgroundSwatch,
      columnTitleColor: columnTitleColor ?? this.columnTitleColor,
      evenRowColor: evenRowColor ?? this.evenRowColor,
      evenRowVariantColor: evenRowVariantColor ?? this.evenRowVariantColor,
      okColor: okColor ?? this.okColor,
      oddRowColor: oddRowColor ?? this.oddRowColor,
      oddRowVariantColor: oddRowVariantColor ?? this.oddRowVariantColor,
      primarySwatch: primarySwatch ?? this.primarySwatch,
      toggleColor: toggleColor ?? this.toggleColor,
      warningColor: warningColor ?? this.warningColor,
    );
  }

  @override
  ThemeExtension<AppColorsExtension> lerp(
    covariant ThemeExtension<AppColorsExtension>? other,
    double t,
  ) {
    if (other is! AppColorsExtension) {
      return this;
    }

    return AppColorsExtension(
      activeToggleColor:
          Color.lerp(activeToggleColor, other.activeToggleColor, t)!,
      backgroundSwatch:
          lerpMaterialColor(backgroundSwatch, other.backgroundSwatch, t),
      columnTitleColor:
          Color.lerp(columnTitleColor, other.columnTitleColor, t)!,
      evenRowColor: Color.lerp(evenRowColor, other.evenRowColor, t)!,
      evenRowVariantColor:
          Color.lerp(evenRowVariantColor, other.evenRowVariantColor, t)!,
      okColor: Color.lerp(okColor, other.okColor, t)!,
      oddRowColor: Color.lerp(oddRowColor, other.oddRowColor, t)!,
      oddRowVariantColor:
          Color.lerp(oddRowVariantColor, other.oddRowVariantColor, t)!,
      primarySwatch: lerpMaterialColor(primarySwatch, other.primarySwatch, t),
      toggleColor: Color.lerp(toggleColor, other.toggleColor, t)!,
      warningColor: Color.lerp(warningColor, other.warningColor, t)!,
    );
  }
}

extension AppThemeExtension on ThemeData {
  AppColorsExtension get appColors => extension<AppColorsExtension>()!;
}
