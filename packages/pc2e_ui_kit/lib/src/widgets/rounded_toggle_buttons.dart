import 'package:custom_sliding_segmented_control/custom_sliding_segmented_control.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:pc2e_ui_kit/src/ui_kit_theme.dart';

class RoundedToggleButtons extends StatefulWidget {
  const RoundedToggleButtons({
    super.key,
    required this._height,
    required this.width,
    required this._children,
    this._value = 0,
  });

  final Map<int, Widget> _children;
  final double _height;
  final int? _value;
  final double width;

  @override
  State<RoundedToggleButtons> createState() => _RoundedToggleButtonsState();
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

class _RoundedToggleButtonsState extends State<RoundedToggleButtons> {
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
      height: widget._height,
      children: {
        for (final child in widget._children.entries.map((entry) {
          final isActive = entry.key == currentValue;

          return (
            entry.key,
            _Themed(
              isSelected: isActive,
              child: Padding(
                padding: const EdgeInsets.only(left: 8, right: 8),
                child: Container(
                  height: 40,
                  width: 80,
                  color: isActive
                      ? Colors.transparent
                      : UiKitTheme.of(context).toggleColor,
                  child: entry.value,
                ),
              ),
            ),
          );
        }).toList())
          child.$1: child.$2,
      },
      fixedWidth: 80,
      padding: 8,
      dividerSettings: const DividerSettings(
        thickness: 8,
        decoration: BoxDecoration(color: Colors.white),
      ),
      decoration: BoxDecoration(color: context.colorSchemePrimary),
      thumbDecoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(4),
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
