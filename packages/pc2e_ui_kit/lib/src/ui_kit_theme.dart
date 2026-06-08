import 'package:flutter/material.dart';

/// The theming contract for [pc2e_ui_kit] widgets.
///
/// The kit depends only on Flutter — it declares the tokens it needs here and
/// reads them via `UiKitTheme.of(context)`. The host app supplies concrete
/// values by registering a [UiKitTheme] in `ThemeData.extensions`, so the kit
/// never depends on the app's palette.
@immutable
class UiKitTheme extends ThemeExtension<UiKitTheme> {
  const UiKitTheme({
    required this.primary,
    required this.onPrimary,
    required this.ink,
    required this.inkDim,
    required this.inkFaint,
    required this.line,
    required this.lineStrong,
    required this.surface,
    required this.surfaceRaised,
    required this.toggleColor,
    required this.menuSurface,
    required this.primaryGradient,
    required this.secondaryGradient,
    required this.primaryShadow,
  });

  final Color primary;
  final Color onPrimary;
  final Color ink;
  final Color inkDim;
  final Color inkFaint;
  final Color line;
  final Color lineStrong;
  final Color surface;
  final Color surfaceRaised;

  /// Background of an unselected segment in toggle controls.
  final Color toggleColor;

  /// Surface of a popup/dropdown overlay (sunken, darker than [surface]).
  final Color menuSurface;
  final LinearGradient primaryGradient;
  final LinearGradient secondaryGradient;
  final List<BoxShadow> primaryShadow;

  /// A translucent tint of [primary] for fills/badges.
  Color primaryFill([double opacity = .16]) =>
      primary.withValues(alpha: opacity);

  static UiKitTheme of(BuildContext context) =>
      Theme.of(context).extension<UiKitTheme>()!;

  @override
  UiKitTheme copyWith({
    Color? primary,
    Color? onPrimary,
    Color? ink,
    Color? inkDim,
    Color? inkFaint,
    Color? line,
    Color? lineStrong,
    Color? surface,
    Color? surfaceRaised,
    Color? toggleColor,
    Color? menuSurface,
    LinearGradient? primaryGradient,
    LinearGradient? secondaryGradient,
    List<BoxShadow>? primaryShadow,
  }) {
    return UiKitTheme(
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      ink: ink ?? this.ink,
      inkDim: inkDim ?? this.inkDim,
      inkFaint: inkFaint ?? this.inkFaint,
      line: line ?? this.line,
      lineStrong: lineStrong ?? this.lineStrong,
      surface: surface ?? this.surface,
      surfaceRaised: surfaceRaised ?? this.surfaceRaised,
      toggleColor: toggleColor ?? this.toggleColor,
      menuSurface: menuSurface ?? this.menuSurface,
      primaryGradient: primaryGradient ?? this.primaryGradient,
      secondaryGradient: secondaryGradient ?? this.secondaryGradient,
      primaryShadow: primaryShadow ?? this.primaryShadow,
    );
  }

  @override
  UiKitTheme lerp(covariant UiKitTheme? other, double t) {
    if (other == null) {
      return this;
    }

    return UiKitTheme(
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      inkDim: Color.lerp(inkDim, other.inkDim, t)!,
      inkFaint: Color.lerp(inkFaint, other.inkFaint, t)!,
      line: Color.lerp(line, other.line, t)!,
      lineStrong: Color.lerp(lineStrong, other.lineStrong, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceRaised: Color.lerp(surfaceRaised, other.surfaceRaised, t)!,
      toggleColor: Color.lerp(toggleColor, other.toggleColor, t)!,
      menuSurface: Color.lerp(menuSurface, other.menuSurface, t)!,
      // Gradients/shadows snap at the midpoint — they rarely animate.
      primaryGradient: t < 0.5 ? primaryGradient : other.primaryGradient,
      secondaryGradient: t < 0.5 ? secondaryGradient : other.secondaryGradient,
      primaryShadow: t < 0.5 ? primaryShadow : other.primaryShadow,
    );
  }
}
