import 'package:flutter/material.dart';

class AppTextTheme extends ThemeExtension<AppTextTheme> {
  const AppTextTheme({
    required this.algebraic,
  });

  final TextStyle algebraic;

  @override
  ThemeExtension<AppTextTheme> copyWith({
    TextStyle? algebraic,
  }) {
    return AppTextTheme(
      algebraic: algebraic ?? this.algebraic,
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
    );
  }
}
