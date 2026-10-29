import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/integration/capture_adapter.dart';
import 'package:playchess2earn/src/features/recording/presentation/widgets/restore_capture_button.dart';

import '../game/support/game_page_harness.dart';

final _t = AppLocale.en.buildSync().recording.capture;

/// The game's room with its restore held open, the way the browser's screen
/// picker stays up for as long as the player takes: every press is counted,
/// and each one waits on [answer]. Its LiveKit room never joins, so it reads
/// as dropped unless [isConnecting] says a join is under way.
class _AskingRoom extends FakeRecordingRoom {
  _AskingRoom(super.room, {super.isConnecting});

  final Completer<CaptureRestoreOutcome> answer = Completer();

  int restoreCalls = 0;

  @override
  Future<CaptureRestoreOutcome> restoreCapture() {
    restoreCalls++;

    return answer.future;
  }
}

/// Pumps Share again over a room whose restore waits on the test, and hands
/// that room back.
Future<_AskingRoom> _pump(
  WidgetTester tester, {
  bool isConnecting = false,
}) async {
  final room = await roomOutsideFakeClock(tester);
  final asking = _AskingRoom(room, isConnecting: isConnecting);

  final container = ProviderContainer(
    overrides: [
      recordingRoomProvider(harnessGameId).overrideWith(() => asking),
    ],
  );

  addTearDown(container.dispose);

  // Watched for the whole test, as the banner around the button keeps it.
  container.listen(recordingRoomProvider(harnessGameId), (_, _) {});

  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: Center(child: RestoreCaptureButton(gameId: harnessGameId)),
          ),
        ),
      ),
    ),
  );

  return asking;
}

/// Answers the press with [outcome], then lets the snack slide in.
Future<void> _answer(
  WidgetTester tester,
  _AskingRoom room,
  CaptureRestoreOutcome outcome,
) async {
  room.answer.complete(outcome);

  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

void main() {
  testWidgets('Share again is the button that restores the capture', (
    tester,
  ) async {
    await _pump(tester);

    expect(
      find.descendant(
        of: find.byKey(E2eKeys.gameRestoreCapture),
        matching: find.text(_t.shareAgain),
      ),
      findsOneWidget,
    );
  });

  testWidgets('a second press while the picker is open asks once', (
    tester,
  ) async {
    final room = await _pump(tester);

    await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
    await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
    await tester.pump();
    await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
    await tester.pump();

    expect(room.restoreCalls, 1);

    await _answer(tester, room, const .restored());

    // Settled: the next press is a press of its own.
    await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
    await tester.pump();

    expect(room.restoreCalls, 2);
  });

  testWidgets('a refused source is said in its own words', (tester) async {
    final room = await _pump(tester);

    await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
    await tester.pump();

    const refusal = CaptureRefusal(missing: {.camera});

    await _answer(tester, room, const .refused(refusal));

    final context = tester.element(find.byType(RestoreCaptureButton));

    expect(find.text(captureRefusalText(context, refusal)), findsOneWidget);
  });

  testWidgets('a restore that worked says nothing', (tester) async {
    final room = await _pump(tester);

    await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
    await tester.pump();
    await _answer(tester, room, const .restored());

    expect(find.byType(SnackBar), findsNothing);
  });

  testWidgets(
    'a press the room could not take yet says to press again, not that it worked',
    (tester) async {
      // Still joining: its own publish brings the camera and the microphone,
      // and the join already under way is the one the next press finds.
      final room = await _pump(tester, isConnecting: true);

      await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
      await tester.pump();
      await _answer(tester, room, const .notAsked());

      expect(find.text(_t.notReady), findsOneWidget);
      expect(room.connectRequests, 0);
    },
  );

  testWidgets(
    'a press over a room that dropped joins it again, so the next press can bring the screen back',
    (tester) async {
      // The SDK gave up on the room — the signalling link lost, its
      // reconnects run out — while the game's own socket stayed up. Nothing
      // else joins it again: the tiles connect only when the game becomes
      // joinable. Without this every press would say the room is still
      // connecting until the server's countdown lost the game.
      final room = await _pump(tester);

      await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
      await tester.pump();
      await _answer(tester, room, const .notAsked());

      expect(room.connectRequests, 1);
      expect(find.text(_t.rejoining), findsOneWidget);
      expect(find.text(_t.notReady), findsNothing);
    },
  );
}
