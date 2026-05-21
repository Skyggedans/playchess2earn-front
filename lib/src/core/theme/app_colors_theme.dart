import 'package:flutter/material.dart';
import 'package:playchess2earn/src/core/utils/colors.dart';

class AppColorsTheme extends ThemeExtension<AppColorsTheme> {
  AppColorsTheme({
    required this.activeToggleColor,
    required this.backgroundSwatch,
    required this.blackPieceColor,
    required this.columnTitleColor,
    required this.evenRowColor,
    required this.evenRowVariantColor,
    required this.oddRowColor,
    required this.oddRowVariantColor,
    required this.okColor,
    required this.primarySwatch,
    required this.toggleColor,
    required this.warningColor,
    required this.whitePieceColor,
  });

  final Color activeToggleColor;
  final Color blackPieceColor;
  final Color columnTitleColor;
  final Color evenRowColor;
  final Color evenRowVariantColor;
  final Color oddRowColor;
  final Color oddRowVariantColor;
  final Color okColor;
  final Color toggleColor;
  final Color warningColor;
  final Color whitePieceColor;
  final MaterialColor backgroundSwatch;
  final MaterialColor primarySwatch;

  @override
  ThemeExtension<AppColorsTheme> copyWith({
    Color? activeToggleColor,
    Color? blackPieceColor,
    Color? columnTitleColor,
    Color? evenRowColor,
    Color? evenRowVariantColor,
    Color? okColor,
    Color? oddRowColor,
    Color? oddRowVariantColor,
    Color? toggleColor,
    Color? warningColor,
    Color? whitePieceColor,
    MaterialColor? backgroundSwatch,
    MaterialColor? primarySwatch,
  }) {
    return AppColorsTheme(
      activeToggleColor: activeToggleColor ?? this.activeToggleColor,
      blackPieceColor: blackPieceColor ?? this.blackPieceColor,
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
      whitePieceColor: whitePieceColor ?? this.whitePieceColor,
    );
  }

  @override
  ThemeExtension<AppColorsTheme> lerp(
    covariant ThemeExtension<AppColorsTheme>? other,
    double t,
  ) {
    if (other is! AppColorsTheme) {
      return this;
    }

    return AppColorsTheme(
      activeToggleColor: Color.lerp(
        activeToggleColor,
        other.activeToggleColor,
        t,
      )!,
      backgroundSwatch: lerpMaterialColor(
        backgroundSwatch,
        other.backgroundSwatch,
        t,
      ),
      blackPieceColor: Color.lerp(blackPieceColor, other.blackPieceColor, t)!,
      columnTitleColor: Color.lerp(
        columnTitleColor,
        other.columnTitleColor,
        t,
      )!,
      evenRowColor: Color.lerp(evenRowColor, other.evenRowColor, t)!,
      evenRowVariantColor: Color.lerp(
        evenRowVariantColor,
        other.evenRowVariantColor,
        t,
      )!,
      okColor: Color.lerp(okColor, other.okColor, t)!,
      oddRowColor: Color.lerp(oddRowColor, other.oddRowColor, t)!,
      oddRowVariantColor: Color.lerp(
        oddRowVariantColor,
        other.oddRowVariantColor,
        t,
      )!,
      primarySwatch: lerpMaterialColor(primarySwatch, other.primarySwatch, t),
      toggleColor: Color.lerp(toggleColor, other.toggleColor, t)!,
      warningColor: Color.lerp(warningColor, other.warningColor, t)!,
      whitePieceColor: Color.lerp(whitePieceColor, other.whitePieceColor, t)!,
    );
  }
}
