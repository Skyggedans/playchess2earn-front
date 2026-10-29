/// Whether this browser can capture the entire screen, and how to tell.
///
/// Selected by a conditional import (`if (dart.library.js_interop)`), the way
/// `core/diagnostics/page_beacon.dart` is. This is the native half: the apps
/// have no screen capture yet (Android needs MediaProjection, iOS a broadcast
/// extension), so a Full game there is the camera and the microphone.
library;

import 'package:livekit_client/livekit_client.dart';

/// Whether a whole screen can be shared here. Never, in an app.
bool browserCanShareScreen() => false;

/// Whether [track] captures an entire screen rather than a tab or a window.
bool isWholeScreen(LocalVideoTrack track) => false;

/// Calls [onEnded] when the browser ends [track]; returns the call that stops
/// listening. A no-op here: nothing is shared that a browser could end.
void Function() whenTrackEnded(LocalTrack track, void Function() onEnded) =>
    () {};

/// Whether the browser has already ended [track]. Never here: nothing is
/// shared that a browser could end.
bool hasTrackEnded(LocalTrack track) => false;
