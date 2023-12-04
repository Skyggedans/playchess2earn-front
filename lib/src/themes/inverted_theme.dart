import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/themes/app_colors_extension.dart';

class InvertedTheme extends StatelessWidget {
  const InvertedTheme({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: context.theme.copyWith(
        cardColor: context.theme.colorScheme.primary,
        iconTheme: context.iconTheme.copyWith(
          color: context.theme.colorScheme.background,
        ),
        sliderTheme: context.sliderTheme.copyWith(
          thumbColor: context.theme.colorScheme.background,
          activeTrackColor: context.theme.appColors.activeToggleColor,
          inactiveTrackColor: context.theme.appColors.activeToggleColor,
        ),
        switchTheme: context.theme.switchTheme.copyWith(
          thumbColor: MaterialStateProperty.resolveWith((states) {
            if (states.contains(MaterialState.disabled)) {
              return context.theme.colorScheme.background;
            } else {
              return context.theme.colorScheme.background;
            }
          }),
          trackOutlineColor:
              MaterialStatePropertyAll(context.theme.colorScheme.background),
        ),
        textButtonTheme: TextButtonThemeData(
          style: context.theme.textButtonTheme.style!.copyWith(
            foregroundColor:
                MaterialStatePropertyAll(context.theme.colorScheme.background),
          ),
        ),
        textTheme: context.textTheme.copyWith(
          titleLarge: context.theme.textTheme.titleLarge!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
          titleMedium: context.theme.textTheme.titleMedium!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
          titleSmall: context.theme.textTheme.titleSmall!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
          bodyLarge: context.theme.textTheme.bodyLarge!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
          bodyMedium: context.theme.textTheme.bodyMedium!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
          bodySmall: context.theme.textTheme.bodySmall!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
          labelLarge: context.theme.textTheme.labelLarge!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
          labelMedium: context.theme.textTheme.labelMedium!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
          labelSmall: context.theme.textTheme.labelSmall!.copyWith(
            color: context.theme.appColors.backgroundSwatch,
          ),
        ),
      ),
      child: DefaultTextStyle(
        style: const TextStyle(color: Colors.blue),
        child: child,
      ),
    );
  }
}
