import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

import 'waits.dart';

/// The browser window at a phone's width: 390 px is 325 logical pixels after
/// the app's 1.2 zoom — the tight phone tier, under 560.
Future<void> usePhoneWindow(PatrolIntegrationTester $) =>
    _resize($, const Size(390, 844), 'a phone');

/// The browser window at a tablet's width. An 820 px tablet is still the
/// phone tier after the zoom (683 logical); 1000 px is 833, inside the
/// tablet's 721–1180.
Future<void> useTabletWindow(PatrolIntegrationTester $) =>
    _resize($, const Size(1000, 900), 'a tablet');

Future<void> _resize(
  PatrolIntegrationTester $,
  Size size,
  String device,
) async {
  logStep('resizing the window to $device (${size.width.toInt()} px)');
  await $.platform.web.resizeWindow(size: size);
  await $.pump(const Duration(milliseconds: 300));
}

/// Taps [finder] once it exists, scrolled into view first: Patrol's `tap()`
/// waits for visibility but does not scroll, and a narrow window puts the
/// controls under the board below the fold.
///
/// Scrolled again until the target can be hit: a form that is still growing —
/// a quote's fee lines, a banner — pushes a button back under the fold after
/// the first scroll, and the tap then waited a minute for a button that was
/// one scroll away (EG-717).
Future<void> tapInView(PatrolIntegrationTester $, PatrolFinder finder) async {
  await finder.waitUntilExists();

  for (var attempt = 0; attempt < 10; attempt++) {
    await $.tester.ensureVisible(finder.first);
    await $.pump(const Duration(milliseconds: 200));

    if (finder.hitTestable().evaluate().isNotEmpty) break;
  }

  await finder.tap();
}

/// Types [text] into [finder] once it exists, scrolled into view first, over
/// whatever it held — the same reason as [tapInView]: a form that scrolls
/// inside its dialog keeps its lower fields below the fold.
Future<void> enterTextInView(
  PatrolIntegrationTester $,
  PatrolFinder finder,
  String text,
) async {
  await finder.waitUntilExists();
  await $.tester.ensureVisible(finder.first);
  await $.pump();
  await finder.enterText(text);
}

/// Closes whatever popup is open (a menu, the head-to-head panel).
Future<void> pressEscape(PatrolIntegrationTester $) async {
  await $.tester.sendKeyEvent(LogicalKeyboardKey.escape);
  await $.pump(const Duration(milliseconds: 300));
}
