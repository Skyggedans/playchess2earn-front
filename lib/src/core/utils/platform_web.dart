import 'package:flutter_web_plugins/flutter_web_plugins.dart';
import 'package:web/web.dart' as web;

Future<void> initPlatformSpecifics() async {
  usePathUrlStrategy();
}

void navigateBack() {
  web.window.history.back();
}

String? currentWebOrigin() => web.window.location.origin;

/// Asked once, read many times: `matchMedia` hands back a fresh object per
/// call and this is read in every build of every hover-revealed control. The
/// list itself stays live, so `matches` still follows a mouse being plugged in
/// or pulled out.
final _hoverQuery = web.window.matchMedia('(any-hover: hover)');

/// What the browser says about hovering — the same capability the design's CSS
/// `:hover` rules depend on, so a hover-only reveal and the mockup it came from
/// agree about which devices get it. `any-hover` rather than `hover`, so a
/// tablet with a mouse counts even while the touchscreen is the primary pointer.
bool? hostHasHoverPointer() => _hoverQuery.matches;
