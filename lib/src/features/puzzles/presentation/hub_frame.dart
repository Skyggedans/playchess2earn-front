import 'package:flutter/widgets.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';

/// The numbers that differ between the two frames the design hands over.
///
/// `design/Puzzles Frames.html` states the hub twice — desktop 1440 and mobile
/// 390 — at hard pixels, and `frames.css` is the whole of the difference: the
/// structure is the same on both, the rhythm and the type are not. This is that
/// file's Flutter half, in one place for the same reason it is one file there.
///
/// The question is answered from the window, the way `@media (max-width: …)`
/// answers it — a block's own room decides how it lays out, but not which frame
/// it is being drawn for.
abstract final class HubFrame {
  static bool isPhone(BuildContext context) =>
      MediaQuery.sizeOf(context).width <= Breakpoints.phone;

  /// Inset inside a panel. `.panel` is 20; `.fx-mobile .panel` is 16.
  static EdgeInsets panelPadding(BuildContext context) =>
      EdgeInsets.all(isPhone(context) ? 16 : 20);

  /// `.section-head h2` — 26, and 23 on the mobile frame.
  static TextStyle sectionTitle(BuildContext context) =>
      AppText.h2.copyWith(fontSize: isPhone(context) ? 23 : 26);

  /// `.panel-head h3` — 19, and 18 on the mobile frame.
  static TextStyle panelTitle(BuildContext context) =>
      AppText.h3.copyWith(fontSize: isPhone(context) ? 18 : 19);

  /// `.mode-name` — 21, and 20 on the mobile frame.
  static TextStyle modeName(BuildContext context) =>
      AppText.h3.copyWith(fontSize: isPhone(context) ? 20 : 21);
}
