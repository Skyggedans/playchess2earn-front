import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

/// What `main()` does before it builds anything, for the suite.
///
/// Every date in the app is formatted in an explicit locale (EG-634), and
/// `intl` **throws** for a locale whose symbols it has not loaded rather than
/// falling back to one it has. Inside a `MaterialApp` the Material
/// localisation delegate loads them; a unit test that formats a date without
/// one — a mapper, a provider, a format helper — has nothing that would.
///
/// Flutter runs only the *nearest* `flutter_test_config.dart` above a test
/// file, so `test/goldens/` has its own and repeats this call. Keep them in
/// step; this one deliberately does nothing else, because a root config that
/// loaded fonts would re-render the whole suite in real type and move every
/// geometry assertion in it.
Future<void> testExecutable(FutureOr<void> Function() testMain) async {
  TestWidgetsFlutterBinding.ensureInitialized();

  await initializeDateFormatting();

  return testMain();
}
