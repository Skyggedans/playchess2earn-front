import 'package:flutter/material.dart';

typedef ButtonBuilder = Widget Function(
  BuildContext context,
  VoidCallback onTap,
);

typedef MenuBuilder = Widget Function(
  BuildContext context,
  double? width,
);

enum MenuPosition {
  top,
  bottom,
}

class RawFlexDropDown extends StatefulWidget {
  const RawFlexDropDown({
    super.key,
    required this.controller,
    required this.buttonBuilder,
    required this.menuBuilder,
    this.alignment = AlignmentDirectional.topStart,
    this.targetAnchor = Alignment.bottomLeft,
    this.offset = const Offset(0, 0),
  });

  final AlignmentGeometry alignment;
  final ButtonBuilder buttonBuilder;
  final OverlayPortalController controller;
  final MenuBuilder menuBuilder;
  final Alignment targetAnchor;
  final Offset offset;

  @override
  State<RawFlexDropDown> createState() => _RawFlexDropDownState();
}

class _RawFlexDropDownState extends State<RawFlexDropDown> {
  final _link = LayerLink();

  /// width of the button after the widget rendered
  double? _buttonWidth;

  void onTap() {
    _buttonWidth = context.size?.width;

    widget.controller.toggle();
  }

  @override
  Widget build(BuildContext context) {
    return CompositedTransformTarget(
      link: _link,
      child: OverlayPortal(
        controller: widget.controller,
        overlayChildBuilder: (BuildContext context) {
          return CompositedTransformFollower(
            link: _link,
            targetAnchor: widget.targetAnchor,
            showWhenUnlinked: false,
            offset: widget.offset,
            child: Align(
              alignment: widget.alignment,
              child: widget.menuBuilder(context, _buttonWidth),
            ),
          );
        },
        child: widget.buttonBuilder(context, onTap),
      ),
    );
  }
}
