import 'package:flutter/material.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';

/// A baked-in UI zoom. The design is dense at native size, so scale the whole
/// view uniformly — text, icons, fixed pixel sizes and the board alike, exactly
/// like a browser zoom — without editing individual tokens. Tune [factor].
///
/// **Everything downstream measures the scaled space, not the window.** A 390px
/// browser window reaches the layout as 325 logical pixels, so every breakpoint
/// fires at `rung × factor` real pixels: the page goes side by side at a real
/// 1176, not at 980. That is what a user browsing at 120% zoom would get, and
/// it is deliberate — but it means a width in this codebase is a *logical*
/// width, and the mockups' numbers are real ones.
///
/// Layout tests must wrap the tree in this too, or they measure a space the app
/// never renders in; `pumpAtWidth` does.
class GlobalUiScale extends StatelessWidget {
  const GlobalUiScale({super.key, required this.child});

  /// 1.0 = native. The user reads the native layout as a touch small; ~1.2
  /// lands around a comfortable 120% browser-zoom.
  ///
  /// The number itself lives in `pc2e_responsive`, beside the width ladder
  /// that is written as the mockups' real pixels over it: a second copy here
  /// could be changed on its own, and every breakpoint would quietly start
  /// firing at the wrong width (EG-632).
  static const double factor = uiZoom;

  /// The logical width the layout sees when the window is [windowWidth] wide.
  static double logicalWidth(double windowWidth) => windowWidth / factor;

  final Widget? child;

  @override
  Widget build(BuildContext context) {
    if (child == null) {
      return const SizedBox.shrink();
    }

    final mq = MediaQuery.of(context);
    // Lay the app out in a logical space shrunk by [factor], then scale that
    // space up to fill the real window — so every size grows by [factor].
    final scaledSize = mq.size / factor;

    return MediaQuery(
      data: mq.copyWith(
        size: scaledSize,
        padding: mq.padding * (1 / factor),
        viewPadding: mq.viewPadding * (1 / factor),
        viewInsets: mq.viewInsets * (1 / factor),
      ),
      child: FittedBox(
        fit: .fill,
        child: SizedBox.fromSize(size: scaledSize, child: child),
      ),
    );
  }
}
