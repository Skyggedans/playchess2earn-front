import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Scoped to `test/goldens/` on purpose.
///
/// Flutter walks up from each test file to the nearest `flutter_test_config.dart`
/// and runs only that one, so a copy of this at `test/` would quietly re-render
/// the whole suite in real type and move every geometry assertion in it. Only
/// the pictures need the real faces.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  await _loadBundledFonts();

  return testMain();
}

/// Registers every family the app declares in pubspec, read back out of the
/// asset bundle the test runner builds.
///
/// A widget test otherwise draws in a placeholder face whose glyphs are all one
/// square, which is fine for measuring boxes and useless for a picture meant to
/// be held against a mockup.
Future<void> _loadBundledFonts() async {
  final manifest =
      json.decode(await rootBundle.loadString('FontManifest.json')) as List;

  for (final entry in manifest.cast<Map<String, dynamic>>()) {
    final loader = FontLoader(entry['family'] as String);

    for (final font in (entry['fonts'] as List).cast<Map<String, dynamic>>()) {
      loader.addFont(rootBundle.load(font['asset'] as String));
    }

    await loader.load();
  }
}
