import 'dart:async';

import 'package:flutter_test/flutter_test.dart';

import '../support/bundled_fonts.dart';

/// Scoped to `test/goldens/` on purpose.
///
/// Flutter walks up from each test file to the nearest `flutter_test_config.dart`
/// and runs only that one, so a copy of this at `test/` would quietly re-render
/// the whole suite in real type and move every geometry assertion in it. Only
/// the pictures need the real faces.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  await loadBundledFonts();

  return testMain();
}
