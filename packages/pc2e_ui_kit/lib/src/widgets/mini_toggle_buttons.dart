import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';

class MiniToggleButtons extends StatefulWidget {
  const MiniToggleButtons({
    super.key,
    required this.height,
    required this.width,
    required this._children,
    this._value = 0,
  });

  final Map<int, Widget> _children;
  final double height;
  final int? _value;
  final double width;

  @override
  State<MiniToggleButtons> createState() => _MiniToggleButtonsState();
}

class _Themed extends StatelessWidget {
  const _Themed({required this._child, required this._isSelected});

  final Widget _child;
  final bool _isSelected;

  @override
  Widget build(BuildContext context) {
    final iconThemeData = context.iconTheme;

    return Theme(
      data: context.theme.copyWith(
        iconTheme: iconThemeData.copyWith(
          color: _isSelected
              ? context.backgroundColor
              : context.colorSchemePrimary,
          size: 14,
        ),
      ),
      child: DefaultTextStyle(
        style: context.bodySmallTextStyle!.copyWith(
          color: _isSelected
              ? context.backgroundColor
              : context.colorSchemePrimary,
        ),
        child: _child,
      ),
    );
  }
}

class _MiniToggleButtonsState extends State<MiniToggleButtons> {
  int? currentValue;

  @override
  void initState() {
    super.initState();

    currentValue = widget._value;
  }

  @override
  Widget build(BuildContext context) {
    return CustomSlidingSegmentedControl<int>(
      initialValue: widget._value,
      height: 18,
      children: {
        for (final child in widget._children.entries.map((entry) {
          return (
            entry.key,
            _Themed(isSelected: entry.key == currentValue, child: entry.value),
          );
        }).toList())
          child.$1: child.$2,
      },
      decoration: BoxDecoration(
        color: context.backgroundColor,
        borderRadius: BorderRadius.circular(14),
      ),
      thumbDecoration: BoxDecoration(
        color: context.colorScheme.primary,
        borderRadius: BorderRadius.circular(10),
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
