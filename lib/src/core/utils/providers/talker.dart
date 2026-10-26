import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker/talker.dart';

part 'talker.g.dart';

/// The app's Talker, debug-only printing to the console (`stdout` natively,
/// `debugPrint` on the web), and nothing else: it touches no global hook.
Talker createTalker() {
  return Talker(
    settings: TalkerSettings(
      enabled: kDebugMode,
      useHistory: true,
      maxHistoryItems: 100,
      useConsoleLogs: true,
    ),
    logger: TalkerLogger(
      output: (message) => message
          .split('\n')
          .forEach((v) => !kIsWeb ? stdout.writeln(v) : debugPrint(v)),
    ),
  );
}

/// Whether this process is a `flutter test` run.
///
/// There the handler being replaced below is the test binding's, and keeping
/// a framework error to ourselves means a test that cannot fail: EG-619's
/// rail overflowed by 166px in eleven widget tests and every one of them was
/// green, because Talker had logged the overflow and nobody else heard of it
/// (EG-623). Under a test, therefore, the error goes both ways.
///
/// The runner sets `FLUTTER_TEST`; a Patrol run on a device does not, and
/// keeps using `e2eOverrides` (see `bootstrap.dart`).
final bool _isUnderTest =
    !kIsWeb && Platform.environment.containsKey('FLUTTER_TEST');

/// [createTalker], plus ownership of `FlutterError.onError` for as long as it
/// lives: in the app framework errors go to Talker and not to the handler it
/// replaced, which would print every one of them a second time.
///
/// Under `flutter test` the error is passed on as well, so the binding still
/// fails the test that drew it ([_isUnderTest]).
@riverpod
Talker talker(Ref ref) {
  final talker = createTalker();
  final defaultOnError = FlutterError.onError;

  FlutterError.onError = (details) {
    talker.handle(details.exception, details.stack);

    if (_isUnderTest) defaultOnError?.call(details);
  };

  ref.onDispose(() {
    FlutterError.onError = defaultOnError;
  });

  return talker;
}
