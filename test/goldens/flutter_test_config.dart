import 'dart:async';

import 'package:flutter/foundation.dart';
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

  final comparator = goldenFileComparator;

  if (comparator is LocalFileComparator) {
    goldenFileComparator = _MachineTolerantComparator(
      comparator.basedir.resolve('goldens_test.dart'),
    );
  }

  return testMain();
}

/// A golden comparison that lets a few hundred pixels differ.
///
/// The pictures are rasterised in software, and two processors do not round
/// every antialiased edge alike: the same commit, in the same CI image, came
/// out 94 pixels away from its golden on the stand's runner and exactly on it
/// on the workstation's (EG-729). An exact match made the goldens belong to
/// one machine. A real change moves thousands of pixels and still fails.
class _MachineTolerantComparator extends LocalFileComparator {
  _MachineTolerantComparator(super.testFile);

  /// The share of a picture's pixels that may differ: 0.01%, about 430 of a
  /// 1440-wide page three thousand pixels tall.
  static const double _tolerance = 0.0001;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );

    if (result.passed || result.diffPercent <= _tolerance) {
      result.dispose();

      return true;
    }

    final error = await generateFailureOutput(result, golden, basedir);

    result.dispose();

    throw FlutterError(error);
  }
}
