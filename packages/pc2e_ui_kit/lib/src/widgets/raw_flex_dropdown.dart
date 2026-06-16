import 'package:flutter/material.dart';

typedef ButtonBuilder =
    Widget Function(BuildContext context, VoidCallback onTap);

typedef MenuBuilder = Widget Function(BuildContext context, double? width);

enum MenuPosition { top, bottom }

class RawFlexDropDown extends StatefulWidget {
  const RawFlexDropDown({
    super.key,
    required this._controller,
    required this._buttonBuilder,
    required this._menuBuilder,
    this._alignment = AlignmentDirectional.topStart,
    this._targetAnchor = Alignment.bottomLeft,
    this._offset = const Offset(0, 0),
  });

  final AlignmentGeometry _alignment;
  final ButtonBuilder _buttonBuilder;
  final OverlayPortalController _controller;
  final MenuBuilder _menuBuilder;
  final Alignment _targetAnchor;
  final Offset _offset;

  @override
  State<RawFlexDropDown> createState() => _RawFlexDropDownState();
}

class _RawFlexDropDownState extends State<RawFlexDropDown> {
  final _link = LayerLink();

  /// width of the button after the widget rendered
  double? _buttonWidth;

  void onTap() {
    _buttonWidth = context.size?.width;

    widget._controller.toggle();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: widget._controller,
        overlayChildBuilder: (BuildContext context) {
          return CompositedTransformFollower(
            link: _link,
            targetAnchor: widget._targetAnchor,
            showWhenUnlinked: false,
            offset: widget._offset,
            child: Align(
              alignment: widget._alignment,
              child: widget._menuBuilder(context, _buttonWidth),
            ),
          );
        },
        child: widget._buttonBuilder(context, onTap),
      ),
    );
  }
}
