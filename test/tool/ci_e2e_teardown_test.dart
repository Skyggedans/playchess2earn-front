import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// A job that times out never reaches its `after_script` unless the script
/// itself is cut short first (EG-858): on 2026-11-25 `e2e-web` hit its wall a
/// minute after it had started a fresh stack, `scripts/e2e-stack.sh down`
/// never ran, and the Anvil chain it left on the stand's runner took the
/// host's memory with it sixteen hours later. RUNNER_SCRIPT_TIMEOUT ends the
/// script early enough for the teardown to fit inside the job's own timeout.
void main() {
  final job = _job(File('.gitlab-ci.yml').readAsStringSync(), 'e2e-web');

  test('the e2e-web teardown still runs when the job hits its wall', () {
    final wall = _minutes(job, 'timeout');
    final script = _minutes(job, 'RUNNER_SCRIPT_TIMEOUT');
    final teardown = _minutes(job, 'RUNNER_AFTER_SCRIPT_TIMEOUT');

    expect(job, contains('scripts/e2e-stack.sh down'));
    expect(script + teardown, lessThan(wall));
  });
}

/// The lines of one top-level job, up to the next top-level key.
String _job(String ci, String name) {
  final lines = ci.split('\n');
  final start = lines.indexOf('$name:');
  final end = lines.indexWhere(
    (line) => RegExp(r'^[A-Za-z#.]').hasMatch(line),
    start + 1,
  );

  return lines.sublist(start, end == -1 ? lines.length : end).join('\n');
}

/// A duration such as `150m` or `'140m'`, in minutes.
int _minutes(String job, String key) {
  final match = RegExp(
    "^\\s+$key:\\s+'?(\\d+)m'?\\s*\$",
    multiLine: true,
  ).firstMatch(job);

  if (match == null) {
    fail('$key is not set in the job');
  }

  return int.parse(match.group(1)!);
}
