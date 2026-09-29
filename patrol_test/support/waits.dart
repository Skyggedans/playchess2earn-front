import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:patrol/patrol.dart';

/// One line of the run's story, `[e2e] …`, the lines tool/e2e_web.sh shows by
/// default: say what the test is about to do, so a failure reads as where it
/// stopped.
void logStep(String message) => debugPrint('[e2e] $message');

/// Pumps real frames until [condition] holds, or fails after [timeout] with
/// [describe]'s account of what it was waiting for, taken at that moment.
///
/// For what Patrol's own waits cannot express — a widget's state rather than
/// its presence (a board's position, a controller flag). Under the no-settle
/// policy every E2E runs with, a wait is the only thing that lets time pass.
Future<void> waitUntil(
  PatrolIntegrationTester $,
  bool Function() condition,
  String Function() describe, {
  Duration timeout = const Duration(seconds: 60),
}) async {
  final deadline = DateTime.now().add(timeout);

  while (!condition()) {
    if (DateTime.now().isAfter(deadline)) {
      fail('gave up after $timeout waiting for ${describe()}');
    }

    await Future<void>.delayed(const Duration(milliseconds: 200));
    await $.pump();
  }
}
