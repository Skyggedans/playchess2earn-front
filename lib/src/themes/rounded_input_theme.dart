import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/utils/extensions.dart';

class RoundedInputTheme extends StatelessWidget {
  const RoundedInputTheme({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Theme(
      data: ThemeData(
        inputDecorationTheme: InputDecorationTheme(
          filled: true,
          fillColor: context.appColors.backgroundSwatch.shade800,
          focusColor: context.appColors.backgroundSwatch.shade800,
          hoverColor: context.appColors.backgroundSwatch.shade800,
          hintStyle: const TextStyle(
            color: Colors.grey,
            fontSize: 14,
            fontWeight: FontWeight.w400,
          ),
          isDense: true,
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(
              color: context.appColors.backgroundSwatch.shade100,
              width: 1,
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(20),
            borderSide: BorderSide(
              color: context.appColors.backgroundSwatch.shade900,
              width: 1,
            ),
          ),
        ),
        textTheme: TextTheme(
          bodyLarge: context.bodyLargeTextStyle!.copyWith(
            color: Colors.white,
          ),
        ),
      ),
      child: child,
    );
  }
}
