import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';

class MiniToggleButtons extends StatefulWidget {
  const MiniToggleButtons({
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
  State<MiniToggleButtons> createState() => _MiniToggleButtonsState();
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

class _MiniToggleButtonsState extends State<MiniToggleButtons> {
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
      height: 18,
      children: {
        for (final child in widget.children.entries.map((entry) {
          return (
            entry.key,
            _Themed(
              isSelected: entry.key == currentValue,
              child: entry.value,
            )
          );
        }).toList())
          child.$1: child.$2
      },
      decoration: BoxDecoration(
        color: context.theme.colorScheme.background,

        borderRadius: BorderRadius.circular(14),
        // border: Border.all(
        //   width: 2,
        //   color: Theme.of(context).colorScheme.primary,
        // ),
      ),
      thumbDecoration: BoxDecoration(
        color: Theme.of(context).colorScheme.primary,
        borderRadius: BorderRadius.circular(10),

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
