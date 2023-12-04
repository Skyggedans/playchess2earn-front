import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/themes/themes.dart';

class RoundedToggleButtons extends StatefulWidget {
  const RoundedToggleButtons({
    super.key,
    required this.height,
    required this.width,
    required this.children,
    this.value = 0,
  });

  final Map<int, Widget> children;
  final double height;
  final int? value;
  final double width;

  @override
  State<RoundedToggleButtons> createState() => _RoundedToggleButtonsState();
}

class _Themed extends StatelessWidget {
  const _Themed({
    super.key,
    required this.child,
    required this.isSelected,
  });

  final Widget child;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final iconThemeData = context.theme.iconTheme;

    return Theme(
      data: context.theme.copyWith(
        iconTheme: iconThemeData.copyWith(
          color: isSelected
              ? context.theme.colorScheme.background
              : context.theme.colorScheme.primary,
          size: 14,
        ),
      ),
      child: DefaultTextStyle(
        style: context.bodySmallTextStyle!.copyWith(
          color: isSelected
              ? context.theme.colorScheme.background
              : context.theme.colorScheme.primary,
        ),
        child: child,
      ),
    );
  }
}

class _RoundedToggleButtonsState extends State<RoundedToggleButtons> {
  int? currentValue;

  @override
  void initState() {
    super.initState();

    currentValue = widget.value;
  }

  @override
  Widget build(BuildContext context) {
    return CustomSlidingSegmentedControl<int>(
      initialValue: widget.value,
      height: widget.height,
      children: {
        for (final child in widget.children.entries.map((entry) {
          final isActive = entry.key == currentValue;

          return (
            entry.key,
            _Themed(
              isSelected: isActive,
              child: Padding(
                padding: const EdgeInsets.only(
                  left: 8,
                  right: 8,
                ),
                child: Container(
                  height: 40,
                  width: 80,
                  color: isActive
                      ? Colors.transparent
                      : context.theme.appColors.toggleColor,
                  child: entry.value,
                ),
              ),
            )
          );
        }).toList())
          child.$1: child.$2
      },
      fixedWidth: 80,
      padding: 8,
      // isShowDivider: true,
      dividerSettings: const DividerSettings(
          thickness: 8,
          decoration: BoxDecoration(
            color: Colors.white,
          )),
      decoration: BoxDecoration(
        color: context.theme.colorScheme.primary,

        // borderRadius: BorderRadius.circular(10),
        // border: Border.all(
        //   width: 2,
        //   color: Theme.of(context).colorScheme.primary,
        // ),
      ),
      thumbDecoration: BoxDecoration(
        color: Colors.white, //context.theme.appColors.toggleColor,
        borderRadius: BorderRadius.circular(4),

        // boxShadow: [
        //   BoxShadow(
        //     color: Colors.black.withOpacity(.3),
        //     blurRadius: 4.0,
        //     spreadRadius: 1.0,
        //     offset: const Offset(
        //       0.0,
        //       2.0,
        //     ),
        //   ),
        // ],
      ),
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInToLinear,
      onValueChanged: (v) {
        setState(() {
          currentValue = v;
        });
      },
    );
  }
}
