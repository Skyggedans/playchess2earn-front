import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:patrol/patrol.dart';
import 'package:playchess2earn/bootstrap.dart';
import 'package:playchess2earn/src/core/diagnostics/expected_errors.dart';

/// Pumps the app exactly as `main()` builds it and runs [body] against it.
///
/// What `main()` adds around the app is its zone guard, and that guard is
/// not only a reporter: it is where an error nobody awaited ends up, and it
/// drops the ones the platform expects (`isExpectedClientError`) — above all
/// a request cancelled because its provider went away before the answer,
/// which happens on every page change. A test cannot run inside `main()`
/// (the binding is Patrol's), so this gives the same verdict here: an
/// expected error is logged and dropped, anything the guard would report
/// fails the test with its own trace. Framework errors reach the binding
/// through `e2eOverrides`, as `lib/bootstrap.dart` explains.
///
/// The guard only sees what runs inside it. In the app that is everything,
/// because `main()` initialises the binding inside the guard, and the engine
/// calls each frame back in the zone its frame callbacks were registered in.
/// Here Patrol registered them in the test's zone, where an escaped cancel
/// ends the test on the spot; so the binding's own callbacks are registered
/// again from inside this zone, and every frame, with every provider it
/// builds, runs where `main()` would have run it.
Future<void> runRealApp(
  PatrolIntegrationTester $,
  Future<void> Function() body,
) {
  final done = Completer<void>();

  runZonedGuarded(
    () async {
      final dispatcher = $.tester.binding.platformDispatcher;

      dispatcher
        ..onBeginFrame = dispatcher.onBeginFrame
        ..onDrawFrame = dispatcher.onDrawFrame;

      await $.pumpWidget(
        buildApp(createAppContainer(extraOverrides: e2eOverrides)),
      );
      await body();

      if (!done.isCompleted) done.complete();
    },
    (error, stack) {
      if (isExpectedClientError(error)) {
        debugPrint('[e2e] dropped, as main()\'s guard does: $error');

        return;
      }

      if (done.isCompleted) {
        debugPrint('[e2e] uncaught after the test finished: $error\n$stack');

        return;
      }

      done.completeError(error, stack);
    },
  );

  return done.future;
}
