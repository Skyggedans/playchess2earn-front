import 'dart:js_interop';
import 'dart:js_interop_unsafe';

// dart_webrtc is flutter_webrtc's web half, which flutter_webrtc re-exports
// only behind `if (dart.library.js_interop)`: the analyzer resolves the native
// branch, where the type does not exist, so it is named from here.
// ignore: depend_on_referenced_packages
import 'package:dart_webrtc/dart_webrtc.dart' show MediaStreamTrackWeb;
import 'package:livekit_client/livekit_client.dart';
import 'package:web/web.dart' as web;

/// Whether this browser can capture an entire screen and report that it did.
///
/// Three things must hold. Not a phone or tablet browser: they have no screen
/// capture, and livekit refuses there before asking. `getDisplayMedia` must
/// exist — `navigator.mediaDevices` itself is absent outside a secure context.
/// And the browser must report `displaySurface`, or a tab could not be told
/// from the whole screen after the grant. Every property is probed with `has`,
/// because one that is absent reads as undefined rather than false.
bool browserCanShareScreen() {
  if (lkPlatformIsWebMobile()) return false;

  final navigator = web.window.navigator;

  if (!navigator.has('mediaDevices')) return false;

  final devices = navigator.mediaDevices;

  if (!devices.has('getDisplayMedia') ||
      !devices.has('getSupportedConstraints')) {
    return false;
  }

  final supported = devices.getSupportedConstraints();

  return supported.has('displaySurface') && supported.displaySurface;
}

/// Whether [track] captures an entire screen rather than a tab or a window.
///
/// Read from the browser's own track: dart_webrtc's `getSettings()` copies the
/// size and the frame rate but drops `displaySurface`.
bool isWholeScreen(LocalVideoTrack track) {
  final mediaStreamTrack = track.mediaStreamTrack;

  if (mediaStreamTrack is! MediaStreamTrackWeb) return false;

  final settings = mediaStreamTrack.jsTrack.getSettings();

  return settings.has('displaySurface') && settings.displaySurface == 'monitor';
}

/// Calls [onEnded] when the browser ends [track] — its own "Stop sharing" bar,
/// a revoked permission, an unplugged device; returns the call that stops
/// listening.
///
/// A listener of its own on the browser's track: livekit already fills the
/// single `onEnded` slot of the webrtc wrapper, and its own ended event is
/// internal. Stopping the track ourselves does not fire `ended`.
void Function() whenTrackEnded(LocalTrack track, void Function() onEnded) {
  final mediaStreamTrack = track.mediaStreamTrack;

  if (mediaStreamTrack is! MediaStreamTrackWeb) return () {};

  void onEvent(web.Event event) => onEnded();

  final jsTrack = mediaStreamTrack.jsTrack;
  final listener = onEvent.toJS;

  jsTrack.addEventListener('ended', listener);

  return () => jsTrack.removeEventListener('ended', listener);
}

/// Whether the browser has already ended [track] — read off its state, since
/// an `ended` fired before anything listened is not fired again.
bool hasTrackEnded(LocalTrack track) {
  final mediaStreamTrack = track.mediaStreamTrack;

  return mediaStreamTrack is MediaStreamTrackWeb &&
      mediaStreamTrack.jsTrack.readyState == 'ended';
}
