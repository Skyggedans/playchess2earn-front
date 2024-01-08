import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:talker/talker.dart';

part 'talker_provider.g.dart';

@riverpod
Talker talker(TalkerRef ref) {
  final talker = Talker(
    settings: TalkerSettings(
      enabled: true,
      useHistory: true,
      maxHistoryItems: 100,
      useConsoleLogs: true,
    ),
    logger: TalkerLogger(
      output: (message) => message.split('\n').forEach(
            (v) => !kIsWeb ? stdout.writeln(v) : debugPrint(v),
          ),
    ),
  );

  final defaultOnError = FlutterError.onError;

  FlutterError.onError = (details) {
    talker.handle(details.exception, details.stack);
  };

  ref.onDispose(() {
    FlutterError.onError = defaultOnError;
  });

  return talker;
}
