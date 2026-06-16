import 'package:collection/collection.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:pc2e_ui_kit/src/ui_kit_theme.dart';

class ToggleButtonBar extends HookWidget {
  const ToggleButtonBar({
    super.key,
    this._selectedIndex,
    this._toggleSize,
    this._gap = 4,
    required this._children,
    required this._onChangeIndex,
  });

  final List<Widget> _children;
  final double _gap;
  final void Function(int index) _onChangeIndex;
  final int? _selectedIndex;
  final Size? _toggleSize;

  @override
  Widget build(BuildContext context) {
    final selected = useState(_selectedIndex);
    const defaultSize = Size(40, 40);

    return LayoutBuilder(
      builder: (context, constraints) {
        final toggleWidth =
            (constraints.maxWidth / _children.length) -
            ((_children.length - 1) * _gap);

        final buttonConstraints = BoxConstraints(
          minHeight: _toggleSize?.height ?? defaultSize.height,
          minWidth: _toggleSize?.width ?? toggleWidth,
        );

        return ToggleButtons(
          borderRadius: const BorderRadius.all(Radius.zero),
          color: context.backgroundColor,
          constraints: buttonConstraints,
          fillColor: Colors.transparent,
          hoverColor: Colors.transparent,
          isSelected: List.generate(
            _children.length,
            (index) => index == selected.value,
          ),
          renderBorder: false,
          splashColor: Colors.transparent,
          children: _children
              .mapIndexed(
                (int index, Widget child) => _ButtonContainer(
                  widget: this,
                  constraints: buttonConstraints,
                  selected: index == selected.value,
                  isFirst: index == 0,
                  isLast: index == _children.length - 1,
                  child: child,
                ),
              )
              .toList(),
          onPressed: (int index) {
            selected.value = index;
            _onChangeIndex(index);
          },
        );
      },
    );
  }
}

class _ButtonContainer extends HookWidget {
  const _ButtonContainer({
    required this._widget,
    required this._constraints,
    required this._selected,
    required this._isFirst,
    required this._isLast,
    required this._child,
  });

  final Widget _child;
  final BoxConstraints _constraints;
  final bool _isFirst;
  final bool _isLast;
  final bool _selected;
  final ToggleButtonBar _widget;

  @override
  Widget build(BuildContext context) {
    final isHovered = useState(false);
    final halfGap = _widget._gap / 2;

    return MouseRegion(
      onEnter: (event) {
        isHovered.value = true;
      },
      onExit: (event) {
        isHovered.value = false;
      },
      child: Container(
        constraints: _constraints,
        margin: EdgeInsets.only(
          left: _isFirst ? 0 : halfGap,
          right: _isLast ? 0 : halfGap,
        ),
        decoration: BoxDecoration(
          borderRadius: const BorderRadius.all(Radius.circular(4)),
          color: isHovered.value
              ? context.toggleButtonsTheme.hoverColor
              : (_selected
                    ? context.toggleButtonsTheme.fillColor
                    : UiKitTheme.of(context).toggleColor),
        ),
        child: Center(child: _child),
      ),
    );
  }
}
