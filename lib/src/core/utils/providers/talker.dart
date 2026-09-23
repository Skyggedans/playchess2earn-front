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

/// [createTalker], plus ownership of `FlutterError.onError` for as long as it
/// lives: framework errors go to Talker and NOT to the handler it replaced.
///
/// A test binding's handler is the one it replaces in a test, so a test that
/// must fail on a framework error overrides this provider with a plain
/// [createTalker] (see `e2eOverrides` in `bootstrap.dart`).
@riverpod
Talker talker(Ref ref) {
  final talker = createTalker();
  final defaultOnError = FlutterError.onError;

  FlutterError.onError = (details) {
    talker.handle(details.exception, details.stack);
  };

  ref.onDispose(() {
    FlutterError.onError = defaultOnError;
  });

  return talker;
}
