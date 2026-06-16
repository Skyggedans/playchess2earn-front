import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ShakeNotification extends Notification {}

class ShakeableDialog extends HookWidget {
  const ShakeableDialog({
    super.key,
    required this._child,
    this._duration = const Duration(milliseconds: 200),
    this._distance = 24,
  });

  final Widget _child;
  final double _distance;
  final Duration _duration;

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(duration: _duration);

    return NotificationListener(
      onNotification: (notification) {
        if (notification is ShakeNotification) {
          controller.reset();
          controller.forward();

          return true;
        }

        return false;
      },
      child: AnimatedBuilder(
        animation: controller,
        builder: (BuildContext context, Widget? child) {
          final dx = sin(controller.value * 2 * pi) * _distance;

          return Transform.translate(offset: Offset(dx, 0), child: child);
        },
        child: _child,
      ),
    );
  }
}
