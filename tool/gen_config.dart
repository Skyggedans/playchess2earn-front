// Generates config.json + lib/app_config.dart for the chosen target.
// Usage: dart run tool/gen_config.dart [dev|prod|test]
//
// `test` is the test-money site (test.playinchess.com): the prod flavor with
// the test API baked in; the Dockerfile builds it with CONFIG_TARGET=test.
import 'dart:io';

import 'config_targets.dart';

Future<void> main(List<String> args) async {
  final name = args.isNotEmpty ? args.first : 'dev';
  final target = configTargets[name];

  if (target == null) {
    stderr.writeln(
      'Unknown target: $name (expected ${configTargets.keys.join(', ')})',
    );
    exit(1);
  }

  final cliArgs = <String>[
    'run',
    'dart_define',
    'generate',
    '--force',
    '--FLAVOR=${target.flavor}',
    for (final entry in target.defines.entries) '--${entry.key}=${entry.value}',
  ];

  final result = await Process.start(
    'dart',
    cliArgs,
    mode: ProcessStartMode.inheritStdio,
  );

  exit(await result.exitCode);
}
