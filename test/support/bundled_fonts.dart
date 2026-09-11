import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Registers every family the app declares in pubspec, read back out of the
/// asset bundle the test runner builds.
///
/// A widget test otherwise draws in a placeholder face whose glyphs are all one
/// square, which is fine for measuring boxes and useless for a picture meant to
/// be held against a mockup — or for a width budget, where the placeholder
/// digits run almost twice as wide as Lato's and would fail a row that fits.
///
/// Called by `test/goldens/flutter_test_config.dart` for every golden, and by
/// the few layout tests that measure real type; the rest of the suite stays in
/// the placeholder face on purpose, so its geometry assertions do not move.
Future<void> loadBundledFonts() async {
  TestWidgetsFlutterBinding.ensureInitialized();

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
