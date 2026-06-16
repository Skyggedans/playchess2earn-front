import 'package:flutter/material.dart';

class DialogPage<T> extends Page<T> {
  final Offset? _anchorPoint;
  final Color? _barrierColor;
  final bool _barrierDismissible;
  final String? _barrierLabel;
  final bool _useSafeArea;
  final CapturedThemes? _themes;
  final WidgetBuilder _builder;

  const DialogPage({
    required this._builder,
    this._anchorPoint,
    this._barrierColor = Colors.black54,
    this._barrierDismissible = true,
    this._barrierLabel,
    this._useSafeArea = true,
    this._themes,
    super.key,
    super.name,
    super.arguments,
    super.restorationId,
  });

  @override
  Route<T> createRoute(BuildContext context) => DialogRoute<T>(
    context: context,
    settings: this,
    builder: _builder,
    anchorPoint: _anchorPoint,
    barrierColor: _barrierColor,
    barrierDismissible: _barrierDismissible,
    barrierLabel: _barrierLabel,
    useSafeArea: _useSafeArea,
    themes: _themes,
  );

  @override
  bool canUpdate(Page<dynamic> other) {
    return false;
  }
}
