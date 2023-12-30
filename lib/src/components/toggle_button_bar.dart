import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/utils/context_extension.dart';

class ToggleButtonBar extends HookWidget {
  const ToggleButtonBar({
    super.key,
    this.selectedIndex,
    this.toggleSize,
    this.gap = 4,
    required this.children,
    required this.onChangeIndex,
  });

  final List<Widget> children;
  final double gap;
  final void Function(int index) onChangeIndex;
  final int? selectedIndex;
  final Size? toggleSize;

  @override
  Widget build(BuildContext context) {
    final selected = useState(selectedIndex);
    const defaultSize = Size(40, 40);

    return LayoutBuilder(
      builder: (context, constraints) {
        final toggleWidth = (constraints.maxWidth / children.length) -
            ((children.length - 1) * gap);

        final buttonConstraints = BoxConstraints(
          minHeight: toggleSize?.height ?? defaultSize.height,
          minWidth: toggleSize?.width ?? toggleWidth,
        );

        return ToggleButtons(
          borderRadius: const BorderRadius.all(Radius.zero),
          color: context.backgroundColor,
          constraints: buttonConstraints,
          fillColor: Colors.transparent,
          hoverColor: Colors.transparent,
          isSelected: List.generate(
            children.length,
            (index) => index == selected.value,
          ),
          renderBorder: false,
          splashColor: Colors.transparent,
          children: children
              .mapIndexed(
                (int index, Widget child) => _ButtonContainer(
                  widget: this,
                  constraints: buttonConstraints,
                  selected: index == selected.value,
                  isFirst: index == 0,
                  isLast: index == children.length - 1,
                  child: child,
                ),
              )
              .toList(),
          onPressed: (int index) {
            selected.value = index;
            onChangeIndex(index);
          },
        );
      },
    );
  }
}

class _ButtonContainer extends HookWidget {
  const _ButtonContainer({
    super.key,
    required this.widget,
    required this.constraints,
    required this.selected,
    required this.isFirst,
    required this.isLast,
    required this.child,
  });

  final Widget child;
  final BoxConstraints constraints;
  final bool isFirst;
  final bool isLast;
  final bool selected;
  final ToggleButtonBar widget;

  @override
  Widget build(BuildContext context) {
    final isHovered = useState(false);
    final halfGap = widget.gap / 2;

    return MouseRegion(
      onEnter: (event) {
        isHovered.value = true;
      },
      onExit: (event) {
        isHovered.value = false;
      },
      child: Container(
        constraints: constraints,
        margin: EdgeInsets.only(
          left: isFirst ? 0 : halfGap,
          right: isLast ? 0 : halfGap,
        ),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(
            Radius.circular(4),
          ),
          color: isHovered.value
              ? context.toggleButtonsTheme.hoverColor
              : (selected
                  ? context.toggleButtonsTheme.fillColor
                  : context.appColors.toggleColor),
        ),
        child: Center(
          child: child,
        ),
      ),
    );
  }
}
