import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzle_telemetry_recorder.dart';
import 'package:playchess2earn/src/features/puzzles/domain/entities/puzzles.dart';

/// A clock the test moves by hand.
class _Clock {
  DateTime now = DateTime(2026, 11, 24, 12);

  void advance(Duration by) => now = now.add(by);
}

PuzzleTelemetryRecorder _recorder(_Clock clock, {bool isWebdriver = false}) =>
    PuzzleTelemetryRecorder(
      platform: .web,
      isWebdriver: isWebdriver,
      now: () => clock.now,
    );

void main() {
  test('a fresh position reports nothing happened yet', () {
    final recorder = _recorder(_Clock())..showPosition(ordinal: 0, ply: 0);

    final telemetry = recorder.snapshot(inputKind: .unknown);

    expect(telemetry.blurCount, 0);
    expect(telemetry.hiddenMs, 0);
    expect(telemetry.pointerEvents, 0);
    expect(telemetry.hasHoveredBeforeMove, isFalse);
    expect(telemetry.inputKind, PuzzleInputKind.unknown);
    expect(telemetry.isWebdriver, isFalse);
    expect(telemetry.platform, PuzzleClientPlatform.web);
  });

  test('counts focus losses, pointer activity and a hover', () {
    final recorder = _recorder(_Clock())
      ..showPosition(ordinal: 0, ply: 0)
      ..recordFocus(.blurred)
      ..recordFocus(.blurred)
      ..recordPointer()
      ..recordPointer()
      ..recordPointer()
      ..recordHover();

    final telemetry = recorder.snapshot(inputKind: .drag);

    expect(telemetry.blurCount, 2);
    expect(telemetry.pointerEvents, 3);
    expect(telemetry.hasHoveredBeforeMove, isTrue);
    expect(telemetry.inputKind, PuzzleInputKind.drag);
  });

  test(
    'adds up the time the page spent hidden, including a gap still open',
    () {
      final clock = _Clock();
      final recorder = _recorder(clock)..showPosition(ordinal: 0, ply: 0);

      recorder.recordFocus(.hidden);
      clock.advance(const Duration(milliseconds: 1500));
      recorder.recordFocus(.visible);
      clock.advance(const Duration(seconds: 3));
      recorder.recordFocus(.hidden);
      clock.advance(const Duration(milliseconds: 250));

      expect(recorder.snapshot(inputKind: .tap).hiddenMs, 1750);
    },
  );

  test('a second hide while already hidden does not restart the gap', () {
    final clock = _Clock();
    final recorder = _recorder(clock)..showPosition(ordinal: 0, ply: 0);

    recorder.recordFocus(.hidden);
    clock.advance(const Duration(milliseconds: 400));
    recorder.recordFocus(.hidden);
    clock.advance(const Duration(milliseconds: 600));
    recorder.recordFocus(.visible);

    expect(recorder.snapshot(inputKind: .tap).hiddenMs, 1000);
  });

  test('starts over when a new position is shown', () {
    final clock = _Clock();
    final recorder = _recorder(clock)
      ..showPosition(ordinal: 0, ply: 0)
      ..recordFocus(.blurred)
      ..recordPointer()
      ..recordHover()
      ..recordFocus(.hidden);

    clock.advance(const Duration(seconds: 2));
    recorder.showPosition(ordinal: 0, ply: 2);
    clock.advance(const Duration(milliseconds: 300));

    final telemetry = recorder.snapshot(inputKind: .tap);

    expect(telemetry.blurCount, 0);
    expect(telemetry.pointerEvents, 0);
    expect(telemetry.hasHoveredBeforeMove, isFalse);
    // Still hidden: only the part of the gap since the new position counts.
    expect(telemetry.hiddenMs, 300);
  });

  test('the same position shown again keeps its counts', () {
    // A rejected move re-renders the position it already had; that is not a
    // new position and must not wipe what happened while it was on screen.
    final recorder = _recorder(_Clock())
      ..showPosition(ordinal: 1, ply: 0)
      ..recordFocus(.blurred)
      ..showPosition(ordinal: 1, ply: 0);

    expect(recorder.snapshot(inputKind: .tap).blurCount, 1);
  });

  test('carries the automation flag it was made with', () {
    final recorder = _recorder(_Clock(), isWebdriver: true)
      ..showPosition(ordinal: 0, ply: 0);

    expect(recorder.snapshot(inputKind: .tap).isWebdriver, isTrue);
  });

  test('clamps every count to the range the server accepts', () {
    // A tab left open for days must still send a move the server takes:
    // blurCount 0..10000, hiddenMs 0..86400000, pointerEvents 0..100000.
    final clock = _Clock();
    final recorder = _recorder(clock)..showPosition(ordinal: 0, ply: 0);

    for (final _ in Iterable<int>.generate(10050)) {
      recorder.recordFocus(.blurred);
    }

    for (final _ in Iterable<int>.generate(100050)) {
      recorder.recordPointer();
    }

    recorder.recordFocus(.hidden);
    clock.advance(const Duration(days: 3));

    final telemetry = recorder.snapshot(inputKind: .tap);

    expect(telemetry.blurCount, 10000);
    expect(telemetry.pointerEvents, 100000);
    expect(telemetry.hiddenMs, 86400000);
  });

  test('a clock that ran backwards never reports negative hidden time', () {
    final clock = _Clock();
    final recorder = _recorder(clock)..showPosition(ordinal: 0, ply: 0);

    recorder.recordFocus(.hidden);
    clock.advance(const Duration(minutes: -5));

    expect(recorder.snapshot(inputKind: .tap).hiddenMs, 0);
  });
}
