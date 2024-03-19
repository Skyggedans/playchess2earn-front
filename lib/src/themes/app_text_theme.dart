import 'package:flutter/material.dart';

class AppTextTheme extends ThemeExtension<AppTextTheme> {
  const AppTextTheme({
    required this.algebraic,
    required this.badge,
  });

  final TextStyle algebraic;
  final TextStyle badge;

  @override
  ThemeExtension<AppTextTheme> copyWith({
    TextStyle? algebraic,
    TextStyle? badge,
  }) {
    return AppTextTheme(
      algebraic: algebraic ?? this.algebraic,
      badge: badge ?? this.badge,
    );
  }

  @override
  ThemeExtension<AppTextTheme> lerp(
    covariant ThemeExtension<AppTextTheme>? other,
    double t,
  ) {
    if (other is! AppTextTheme) {
      return this;
    }

    return AppTextTheme(
      algebraic: TextStyle.lerp(algebraic, other.algebraic, t)!,
      badge: TextStyle.lerp(badge, other.badge, t)!,
    );
  }
}
