import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/capture_lapse_banner.dart';
import 'package:playchess2earn/src/features/recording/application/missing_capture.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/game_page_harness.dart';

final _l10n = AppLocale.en.buildSync().game.connection.captureLapse;

/// This player's socket, up for the whole test — the real notifier follows a
/// live one.
class _Online extends GameConnection {
  @override
  GameConnectionState build(String gameId) => const GameConnectionState();
}

/// What a lapsed screen looks like from here: the camera and the microphone
/// on the air, the screen not.
class _ScreenMissing extends MissingCapture {
  @override
  Set<CaptureSource> build(String gameId) => {.screen};
}

/// The game's room, minus LiveKit, counting the presses of Share again it is
/// asked to restore.
class _RestoringRoom extends FakeRecordingRoom {
  _RestoringRoom(super.room);

  int restoreCalls = 0;

  @override
  Future<CaptureRestoreOutcome> restoreCapture() async {
    restoreCalls++;

    return const .restored();
  }
}

/// Every room the page made for the game — one per read while nothing keeps
/// it — and the presses they took between them.
class _Rooms {
  final List<_RestoringRoom> made = [];

  int get restoreCalls => made.fold(0, (sum, room) => sum + room.restoreCalls);
}

/// The whole game page of a Full game white plays, with white's screen
/// lapsed and the server's countdown running, at a logical [width] by
/// [height].
Future<_Rooms> _pump(
  WidgetTester tester, {
  required double width,
  required double height,
}) async {
  final liveKit = await roomOutsideFakeClock(tester);
  final rooms = _Rooms();

  await pumpGamePage(
    tester,
    width: width,
    height: height,
    state: harnessGame(),
    presence: GamePresence(
      gameId: harnessGameId,
      whiteCaptureDeadline: DateTime.now().add(const Duration(seconds: 20)),
    ),
    recordingRoom: () {
      final room = _RestoringRoom(liveKit);

      rooms.made.add(room);

      return room;
    },
    overrides: [
      gameConnectionProvider(harnessGameId).overrideWith(_Online.new),
      missingCaptureProvider(harnessGameId).overrideWith(_ScreenMissing.new),
      isScreenCaptureSupportedProvider.overrideWithValue(true),
    ],
  );

  // The banner first asks for the presence frame in the frame the game
  // arrives in, and the answer lands a frame later.
  await tester.pump();

  return rooms;
}

/// [rect] lies wholly inside [bounds].
void _expectInside(Rect rect, Rect bounds, String what) {
  expect(bounds.expandToInclude(rect), bounds, reason: '$what at $rect');
}

/// The banner is drawn on the page with height, inside the first screenful
/// — a player under a countdown must not have to scroll to find it — and
/// Share again sits inside it, under its sentence, and takes the press.
Future<void> _expectBannerShownAndPressable(
  WidgetTester tester,
  _Rooms rooms,
) async {
  final viewport =
      Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;

  // Inside the banner: the game clocks read m:ss too.
  Finder inBanner(Finder finder) =>
      find.descendant(of: find.byType(CaptureLapseBanner), matching: finder);

  final banner = tester.getRect(find.byType(CaptureLapseBanner));
  final title = tester.getRect(inBanner(find.text(_l10n.title)));
  final message = tester.getRect(
    inBanner(find.textContaining(RegExp(r'\d:\d\d'))),
  );

  final share = tester.getRect(
    inBanner(find.byKey(E2eKeys.gameRestoreCapture)),
  );

  expect(banner.height, greaterThan(0));
  expect(share.height, greaterThan(0));
  _expectInside(banner, viewport, 'the banner');
  _expectInside(title, banner, 'the title');
  _expectInside(message, banner, 'the countdown');
  _expectInside(share, banner, 'Share again');

  // Under the sentence, at its start: beside it, the button would take the
  // width the sentence needs on a narrow phone.
  expect(share.top, greaterThanOrEqualTo(message.bottom));
  expect(share.left, message.left);
  expect(message.left, title.left);
  expect(tester.takeException(), isNull);

  await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
  await tester.pump();

  expect(rooms.restoreCalls, 1);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets(
    'the narrowest phone shows a lapsed capture under the info bar and takes the press of Share again',
    (tester) async {
      final rooms = await _pump(tester, width: 320, height: 568);

      await _expectBannerShownAndPressable(tester, rooms);
    },
  );

  testWidgets(
    'a phone shows a lapsed capture under the info bar and takes the press of Share again',
    (tester) async {
      final rooms = await _pump(tester, width: 390, height: 844);

      await _expectBannerShownAndPressable(tester, rooms);
    },
  );

  testWidgets(
    'a desktop shows a lapsed capture under the info bar and takes the press of Share again',
    (tester) async {
      final rooms = await _pump(tester, width: 1440, height: 900);

      await _expectBannerShownAndPressable(tester, rooms);
    },
  );
}
