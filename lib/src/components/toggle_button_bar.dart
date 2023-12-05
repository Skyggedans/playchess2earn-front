import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:playchess2earn/src/themes/app_colors_extension.dart';

class ToggleButtonBar extends StatefulWidget {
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
  State<ToggleButtonBar> createState() => _ToggleButtonBarState();
}

class _ToggleButtonBarState extends State<ToggleButtonBar> {
  int? _selectedIndex;

  @override
  void initState() {
    super.initState();

    _selectedIndex = widget.selectedIndex;
  }

  @override
  Widget build(BuildContext context) {
    const defaultSize = Size(40, 40);

    return LayoutBuilder(
      builder: (context, constraints) {
        final toggleWidth = (constraints.maxWidth / widget.children.length) -
            ((widget.children.length - 1) * widget.gap);

        final buttonConstraints = BoxConstraints(
          minHeight: widget.toggleSize?.height ?? defaultSize.height,
          minWidth: widget.toggleSize?.width ?? toggleWidth,
        );

        return ToggleButtons(
          borderRadius: const BorderRadius.all(Radius.zero),
          color: context.theme.colorScheme.background,
          constraints: buttonConstraints,
          fillColor: Colors.transparent,
          hoverColor: Colors.transparent,
          isSelected: List.generate(
            widget.children.length,
            (index) => index == _selectedIndex,
          ),
          renderBorder: false,
          splashColor: Colors.transparent,
          children: widget.children
              .mapIndexed(
                (int index, Widget child) => _ButtonContainer(
                  widget: widget,
                  constraints: buttonConstraints,
                  selected: index == _selectedIndex,
                  isFirst: index == 0,
                  isLast: index == widget.children.length - 1,
                  child: child,
                ),
              )
              .toList(),
          onPressed: (int index) {
            setState(() {
              _selectedIndex = index;
            });
          },
        );
      },
    );
  }
}

class _ButtonContainer extends StatefulWidget {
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
  State<_ButtonContainer> createState() => _ButtonContainerState();
}

class _ButtonContainerState extends State<_ButtonContainer> {
  bool isHovered = false;

  @override
  Widget build(BuildContext context) {
    final halfGap = widget.widget.gap / 2;

    return MouseRegion(
      onEnter: (event) {
        setState(() {
          isHovered = true;
        });
      },
      onExit: (event) {
        setState(() {
          isHovered = false;
        });
      },
      child: Container(
        constraints: widget.constraints,
        margin: EdgeInsets.only(
          left: widget.isFirst ? 0 : halfGap,
          right: widget.isLast ? 0 : halfGap,
        ),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(
            Radius.circular(4),
          ),
          color: isHovered
              ? context.theme.toggleButtonsTheme.hoverColor
              : (widget.selected
                  ? context.theme.toggleButtonsTheme.fillColor
                  : context.theme.appColors.toggleColor),
        ),
        child: Center(
          child: widget.child,
        ),
      ),
    );
  }
}
