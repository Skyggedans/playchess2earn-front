import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

import '../support/bundled_fonts.dart';

/// Scoped to `test/goldens/` on purpose.
///
/// Flutter walks up from each test file to the nearest `flutter_test_config.dart`
/// and runs only that one, so a copy of this at `test/` would quietly re-render
/// the whole suite in real type and move every geometry assertion in it. Only
/// the pictures need the real faces.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Only the nearest config runs, so the root one's date setup is repeated
  // here rather than inherited (EG-634).
  await initializeDateFormatting();
  await loadBundledFonts();

  return testMain();
}
