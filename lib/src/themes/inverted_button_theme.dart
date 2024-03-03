// ignore_for_file: deprecated_member_use

import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/utils/utils.dart';

class InvertedButtonTheme extends StatelessWidget {
  const InvertedButtonTheme({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: context.theme.copyWith(
        filledButtonTheme: FilledButtonThemeData(
          style: context.theme.filledButtonTheme.style!.copyWith(
            foregroundColor: MaterialStatePropertyAll(context.primaryColor),
            backgroundColor: MaterialStateProperty.resolveWith((states) {
              if (states.contains(MaterialState.hovered)) {
                return context.appColors.backgroundSwatch.shade900;
              }

              return context.appColors.backgroundSwatch.shade700;
            }),
          ),
        ),
      ),
      child: child,
    );
  }
}
