import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The third gap in client-error reporting: a load that never reaches Dart.
///
/// A 404 on `main.dart.js`, a CanvasKit that will not load, a JS exception
/// before `main()` — no Dart hook can hear any of them, because no Dart is
/// running. The only reporter that can is a few lines of JS in the page
/// itself, and the only thing that can test those lines here is the page: this
/// suite has no JS runtime.
///
/// So this reads the file. It is a weak test of behaviour and a strong test of
/// presence, which is the actual risk: `web/index.html` is a file Flutter
/// generates, and a `flutter create` over this project — the usual way the
/// file is "upgraded" — would silently take the reporter out again.
void main() {
  late String index;

  setUpAll(() {
    index = File('web/index.html').readAsStringSync();
  });

  test('a failure before Dart runs is reported as BOOT', () {
    expect(index, contains("kind: 'BOOT'"));
    expect(index, contains("source: 'index.html'"));
    expect(index, contains("'/client-errors'"));
  });

  test('the listener is registered in the capture phase', () {
    // Without `true` a 404 on main.dart.js is never heard: a failed resource
    // load fires at the element and does not bubble to window.
    expect(index, contains("addEventListener('error', onError, true)"));
    expect(index, contains("addEventListener('unhandledrejection', onError)"));
  });

  test('it hands over to the Dart hooks at the first frame', () {
    // Past the first frame the app's own handlers are installed, and this one
    // would only duplicate them.
    expect(index, contains("'flutter-first-frame'"));
    expect(index, contains("removeEventListener('error', onError, true)"));
  });

  test('the build the page came from is stamped on the report', () {
    // The reports name a build so the stored source map can read their
    // frames; a boot failure is the one report that cannot read the
    // dart-define, so the page carries it in a meta tag the image stamps.
    expect(index, contains('name="pc2e-build"'));
    expect(index, contains("meta[name=\"pc2e-build\"]"));
  });

  test('the image stamps that meta tag with the build id', () {
    final dockerfile = File('Dockerfile').readAsStringSync();

    expect(dockerfile, contains('name=\\"pc2e-build\\" content='));
  });

  test('the page can reach the endpoint from its own origin', () {
    // The page has no way to know the API base URL — it is a dart-define —
    // so the beacon goes to its own origin and nginx forwards it.
    final nginx = File('nginx.conf').readAsStringSync();

    expect(nginx, contains('location = /client-errors'));
  });
}
