// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/capture_lapse_banner.dart';
import 'package:playchess2earn/src/features/recording/application/missing_capture.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';

import 'support/game_page_harness.dart';

const _gameId = harnessGameId;

final _l10n = AppLocale.en.buildSync().game.connection.captureLapse;

/// A connection state fixed for the test — the real notifier derives it from a
/// live socket.
class _StubGameConnection extends GameConnection {
  _StubGameConnection(this._state);

  final GameConnectionState _state;

  @override
  GameConnectionState build(String gameId) => _state;
}

/// What this client misses, declared rather than read from a room, and how
/// often anything asked: an Off game must never ask, since asking opens the
/// game's room.
class _StubMissingCapture extends MissingCapture {
  _StubMissingCapture(this._missing, this._app);

  final Set<CaptureSource> _missing;
  final _App _app;

  @override
  Set<CaptureSource> build(String gameId) {
    _app.missingBuilds++;

    return _missing;
  }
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

/// What the banners were given and what they did with it.
class _App {
  int missingBuilds = 0;

  /// Every room made for the game — one per read while nothing keeps it.
  final List<_RestoringRoom> rooms = [];

  int get restoreCalls => rooms.fold(0, (sum, room) => sum + room.restoreCalls);
}

/// A deadline [seconds] from now — negative for one already passed.
DateTime _in(double seconds) =>
    DateTime.now().add(Duration(milliseconds: (seconds * 1000).round()));

/// Both banners over [gameState] (a recorded game seen by white, unless it
/// says otherwise) and [presence], as the info-bar section stacks them.
Future<_App> _pump(
  WidgetTester tester, {
  GameState? gameState,
  GamePresence presence = const GamePresence(gameId: _gameId),
  GameConnectionState connection = const GameConnectionState(),
  Set<CaptureSource> missing = const {},
  bool isScreenCapable = true,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final app = _App();
  final liveKit = await roomOutsideFakeClock(tester);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        gameConnectionProvider(
          _gameId,
        ).overrideWith(() => _StubGameConnection(connection)),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => StubGameStateFeed(gameState ?? harnessGame())),
        gamePresenceFeedProvider(
          _gameId,
        ).overrideWith((ref) => Stream.value(presence)),
        missingCaptureProvider(
          _gameId,
        ).overrideWith(() => _StubMissingCapture(missing, app)),
        recordingRoomProvider(_gameId).overrideWith(() {
          final room = _RestoringRoom(liveKit);

          app.rooms.add(room);

          return room;
        }),
        isScreenCaptureSupportedProvider.overrideWithValue(isScreenCapable),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: Column(
              crossAxisAlignment: .stretch,
              children: [
                CaptureLapseBanner(gameId: _gameId),
                OpponentCaptureBanner(gameId: _gameId),
              ],
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();

  return app;
}

/// Any `m:ss` reading on the page.
final _anyCountdown = find.textContaining(RegExp(r'\d:\d\d'));

void main() {
  testWidgets(
    'GR-PRES-17: a lapsed capture counts down to the deadline the frame carries, for the player who must restore it and for the opponent',
    (tester) async {
      // White's capture lapsed: 20.9 s are left, which reads 0:21 — the last
      // second is shown until it has gone, as on the game clocks. Not 20.5:
      // the banner reads the real clock, and on a loaded CI machine the pump
      // took more than the half second that left before the reading turned
      // to 0:20 (EG-729).
      await _pump(
        tester,
        presence: GamePresence(
          gameId: _gameId,
          whiteCaptureDeadline: _in(20.9),
        ),
      );

      expect(find.text(_l10n.title), findsOneWidget);
      expect(find.text(_l10n.countdown(time: '0:21')), findsOneWidget);
      expect(find.byKey(E2eKeys.gameRestoreCapture), findsOneWidget);
      expect(find.text(_l10n.opponentTitle), findsNothing);

      // The same frame on black's board: told, counted down, and given
      // nothing to press — the server settles it, not a claim.
      await _pump(
        tester,
        gameState: harnessGame(ownSide: .black),
        presence: GamePresence(
          gameId: _gameId,
          whiteCaptureDeadline: _in(20.9),
        ),
      );

      expect(find.text(_l10n.opponentTitle), findsOneWidget);
      expect(find.text(_l10n.opponentCountdown(time: '0:21')), findsOneWidget);
      expect(find.byKey(E2eKeys.gameRestoreCapture), findsNothing);
      expect(find.text(_l10n.title), findsNothing);
    },
  );

  testWidgets('the lapsing player can share again from the banner', (
    tester,
  ) async {
    final app = await _pump(
      tester,
      presence: GamePresence(gameId: _gameId, whiteCaptureDeadline: _in(20)),
    );

    await tester.tap(find.byKey(E2eKeys.gameRestoreCapture));
    await tester.pump();

    expect(app.restoreCalls, 1);
  });

  testWidgets(
    'a capture missing here shows the banner before the server counts',
    (tester) async {
      // A reload, or a rematch round's new room: the camera and the
      // microphone are back on the air, the screen is not, and the server's
      // 30 seconds have not started.
      await _pump(tester, missing: {.screen});

      expect(find.text(_l10n.title), findsOneWidget);
      expect(find.text(_l10n.notShared), findsOneWidget);
      expect(find.byKey(E2eKeys.gameRestoreCapture), findsOneWidget);
      expect(_anyCountdown, findsNothing);
    },
  );

  testWidgets(
    'a device that cannot share a screen is asked for its camera and microphone alone',
    (tester) async {
      await _pump(tester, missing: {.camera}, isScreenCapable: false);

      expect(find.text(_l10n.notSharedNoScreen), findsOneWidget);
      expect(find.text(_l10n.notShared), findsNothing);

      await _pump(
        tester,
        presence: GamePresence(
          gameId: _gameId,
          whiteCaptureDeadline: _in(20.9),
        ),
        isScreenCapable: false,
      );

      expect(find.text(_l10n.countdownNoScreen(time: '0:21')), findsOneWidget);
    },
  );

  testWidgets('a deadline from a lapse already settled is not a countdown', (
    tester,
  ) async {
    // The round was settled on it; a rematch round is not sent a new frame,
    // so the old deadline is still the last one seen.
    await _pump(
      tester,
      presence: GamePresence(
        gameId: _gameId,
        whiteCaptureDeadline: _in(-11),
        blackCaptureDeadline: _in(-11),
      ),
    );

    expect(find.text(_l10n.title), findsNothing);
    expect(find.text(_l10n.settling), findsNothing);
    expect(find.text(_l10n.opponentTitle), findsNothing);
    expect(find.text(_l10n.opponentSettling), findsNothing);
  });

  testWidgets('a passed deadline says the game is being settled', (
    tester,
  ) async {
    await _pump(
      tester,
      presence: GamePresence(gameId: _gameId, whiteCaptureDeadline: _in(-1)),
    );

    expect(find.text(_l10n.title), findsOneWidget);
    expect(find.text(_l10n.settling), findsOneWidget);
    expect(_anyCountdown, findsNothing);
  });

  testWidgets("the opponent's passed deadline says the game is being settled", (
    tester,
  ) async {
    await _pump(
      tester,
      presence: GamePresence(gameId: _gameId, blackCaptureDeadline: _in(-1)),
    );

    expect(find.text(_l10n.opponentTitle), findsOneWidget);
    expect(find.text(_l10n.opponentSettling), findsOneWidget);
  });

  testWidgets(
    'a player whose own connection dropped sees the connection cover, not this',
    (tester) async {
      await _pump(
        tester,
        connection: GameConnectionState(
          isOnline: false,
          offlineSince: DateTime.now(),
        ),
        presence: GamePresence(
          gameId: _gameId,
          whiteCaptureDeadline: _in(20),
          blackCaptureDeadline: _in(20),
        ),
        missing: {.screen},
      );

      expect(find.text(_l10n.title), findsNothing);
      expect(find.text(_l10n.opponentTitle), findsNothing);
    },
  );

  testWidgets('an offline opponent is the offline strip, not this', (
    tester,
  ) async {
    await _pump(
      tester,
      presence: GamePresence(
        gameId: _gameId,
        isBlackOnline: false,
        blackCaptureDeadline: _in(20),
      ),
    );

    expect(find.text(_l10n.opponentTitle), findsNothing);
  });

  testWidgets('a spectator is shown neither banner', (tester) async {
    final app = await _pump(
      tester,
      gameState: harnessGame(isSpectator: true, ownSide: null),
      presence: GamePresence(
        gameId: _gameId,
        whiteCaptureDeadline: _in(20),
        blackCaptureDeadline: _in(20),
      ),
      missing: {.screen},
    );

    expect(find.text(_l10n.title), findsNothing);
    expect(find.text(_l10n.opponentTitle), findsNothing);
    expect(app.missingBuilds, 0);
  });

  testWidgets('a game that is over shows neither banner', (tester) async {
    await _pump(
      tester,
      gameState: harnessGame(status: .forfeited),
      presence: GamePresence(
        gameId: _gameId,
        whiteCaptureDeadline: _in(-1),
        blackCaptureDeadline: _in(-1),
      ),
      missing: {.screen},
    );

    expect(find.text(_l10n.title), findsNothing);
    expect(find.text(_l10n.opponentTitle), findsNothing);
  });

  testWidgets('an unrecorded game shows nothing and opens no room', (
    tester,
  ) async {
    final app = await _pump(
      tester,
      gameState: harnessGame(isRecordable: false),
      presence: GamePresence(
        gameId: _gameId,
        whiteCaptureDeadline: _in(20),
        blackCaptureDeadline: _in(20),
      ),
      missing: {.screen},
    );

    expect(find.text(_l10n.title), findsNothing);
    expect(find.text(_l10n.opponentTitle), findsNothing);
    expect(app.missingBuilds, 0);
    expect(app.rooms, isEmpty);
  });

  testWidgets('a tournament game shows nothing and asks nothing of its room', (
    tester,
  ) async {
    // An arena game is recorded, yet its player held no seating grant: the
    // room publishes the camera and the microphone alone, so the screen
    // always reads missing here — and the server runs no lapse outside the
    // lobby's Full games, so a countdown threat would never be carried out.
    final app = await _pump(
      tester,
      gameState: harnessGame(type: .tournament),
      presence: GamePresence(
        gameId: _gameId,
        whiteCaptureDeadline: _in(20),
        blackCaptureDeadline: _in(20),
      ),
      missing: {.screen},
    );

    expect(find.text(_l10n.title), findsNothing);
    expect(find.text(_l10n.notShared), findsNothing);
    expect(find.text(_l10n.opponentTitle), findsNothing);
    expect(find.byKey(E2eKeys.gameRestoreCapture), findsNothing);
    expect(app.missingBuilds, 0);
  });
}
