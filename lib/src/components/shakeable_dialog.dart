import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

class ShakeNotification extends Notification {}

class ShakeableDialog extends HookWidget {
  const ShakeableDialog({
    super.key,
    required this.child,
    this.duration = const Duration(milliseconds: 200),
    this.distance = 24,
  });

  final Widget child;
  final double distance;
  final Duration duration;

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(
      duration: duration,
    );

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
          final dx = sin(controller.value * 2 * pi) * distance;

          return Transform.translate(
            offset: Offset(dx, 0),
            child: child,
          );
        },
        child: child,
      ),
    );
  }
}
