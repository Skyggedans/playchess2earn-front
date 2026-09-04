import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// How long the green wash takes to fade back into the row's own gold.
const _flashDuration = Duration(milliseconds: 1100);

/// `@keyframes boostFlash` — a row confirming, in place, that it just moved.
///
/// Before this the only sign a boost had worked was a toast and a silently
/// reordered list, which on a board of sixteen near-identical rows is no sign at
/// all: the viewer had to find their own game again to see that anything
/// happened.
///
/// A wash over the row rather than a moving row: the list is refetched, so the
/// widget at the new position is a different element and there is no continuous
/// thing to slide.
class BoostFlash extends HookWidget {
  const BoostFlash({super.key, required this._isActive, required this._child});

  final bool _isActive;
  final Widget _child;

  @override
  Widget build(BuildContext context) {
    final controller = useAnimationController(duration: _flashDuration);

    useEffect(() {
      if (_isActive) {
        controller.forward(from: 0);
      }

      return null;
    }, [_isActive]);

    if (!_isActive) {
      return _child;
    }

    return AnimatedBuilder(
      animation: controller,
      builder: (context, child) {
        final fade = Curves.easeOut.transform(controller.value);

        return DecoratedBox(
          decoration: BoxDecoration(
            color: Color.lerp(Palette.greenFill16, Colors.transparent, fade),
          ),
          child: child,
        );
      },
      child: _child,
    );
  }
}

/// The `▲` the mockup puts beside a rank that has just risen.
class BoostRiseMark extends StatelessWidget {
  const BoostRiseMark({super.key});

  @override
  Widget build(BuildContext context) {
    return Text('▲', style: AppText.badge.copyWith(color: Palette.green));
  }
}
