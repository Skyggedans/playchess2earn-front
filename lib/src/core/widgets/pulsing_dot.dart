import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';

/// A status dot that fades between full and dim opacity on a ~1.2s loop — the
/// live "recording" / "to move" pulse (the mockup's `pulse2` keyframe).
///
/// Still, at full strength, when the device asks for reduced motion.
class PulsingDot extends HookWidget {
  const PulsingDot({super.key, required this.color, this.size = 7});

  final Color color;
  final double size;

  @override
  Widget build(BuildContext context) {
    final isStill = MediaQuery.disableAnimationsOf(context);

    final controller = useAnimationController(
      duration: const Duration(milliseconds: 600),
    );

    useEffect(() {
      if (isStill) {
        controller.stop();
      } else {
        controller.repeat(reverse: true);
      }

      return null;
    }, [controller, isStill]);

    final dot = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(color: color, shape: BoxShape.circle),
    );

    if (isStill) return dot;

    return FadeTransition(
      opacity: controller.drive(
        Tween(begin: 1.0, end: 0.25).chain(CurveTween(curve: Curves.easeInOut)),
      ),
      child: dot,
    );
  }
}
