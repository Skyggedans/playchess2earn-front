import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/entities/spectator.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/waiting_room_block.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/entities/capture_grant.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

const _gameId = 'aZ9K2mQ7';

final _translations = AppLocale.en.buildSync();
final _l10n = _translations.game.waitingRoom;
final _capture = _translations.recording.capture;

/// A spectator list fixed by the test — no REST snapshot, no STOMP.
class _StubSpectatorsFeed extends SpectatorsFeed {
  _StubSpectatorsFeed(this._count);

  final int _count;

  @override
  Stream<GameAudience> build(String gameId) => Stream.value(
    GameAudience(
      viewers: _count,
      spectators: IList(
        List.generate(
          _count,
          (index) =>
              Spectator(userId: index, nickname: 'watcher$index', rating: 1500),
        ),
      ),
    ),
  );
}

/// The game feed without a socket behind it.
class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

GameState _waitingGame({
  bool isSpectator = false,
  bool isRecordable = true,
  int? rating = 1163,
  GameStatus status = GameStatus.waitingForOpponent,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerTime: const Duration(minutes: 30),
  blackPlayerTime: const Duration(minutes: 30),
  status: status,
  isSpectator: isSpectator,
  lobbyGame: Game.defaults().copyWith(
    id: _gameId,
    timeLimit: .limited,
    recordable: isRecordable,
    bet: Money.fromNum(10, isoCode: 'USDT'),
    whitePlayer: rating == null
        ? null
        : User(id: 1, nickname: 'you', rating: rating),
  ),
);

class _Harness {
  _Harness(this.container, this.devices);

  final ProviderContainer container;
  final FakeCaptureDevices devices;

  CaptureGrant? get grant => container.read(captureGrantProvider);
}

/// Pumps the card for [gameState]; [isHeld] first asks for a grant and holds
/// it for this table, as the click that created it does.
Future<_Harness> _pump(
  WidgetTester tester, {
  GameState? gameState,
  FakeCaptureDevices? devices,
  bool isHeld = false,
  int spectatorCount = 0,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  final capture = devices ?? FakeCaptureDevices();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState ?? _waitingGame())),
        captureDevicesRepositoryProvider.overrideWithValue(capture),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, nickname: 'you', rating: 1163),
        ),
        spectatorsFeedProvider(
          _gameId,
        ).overrideWith(() => _StubSpectatorsFeed(spectatorCount)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: WaitingRoomBlock(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump();

  final container = ProviderScope.containerOf(
    tester.element(find.byType(WaitingRoomBlock)),
  );

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  if (isHeld) {
    final grants = container.read(captureGrantProvider.notifier);

    await grants.request();
    grants.holdFor(const .waiting(_gameId));
  }

  await tester.pump();

  return _Harness(container, capture);
}

/// Presses Share again, then lets the grant and the snack's slide-in settle.
///
/// Not `pumpAndSettle`: the matchmaking spinner animates for as long as the
/// table is open, so nothing on this card ever settles.
Future<void> _shareAgain(WidgetTester tester) async {
  await tester.tap(find.text(_l10n.shareAgain));
  await tester.pump();
  await tester.pump(const Duration(milliseconds: 750));
}

/// The sentence a refusal of [sources] is said in.
String _requires(String sources) =>
    '${_capture.requires(sources: sources)} ${_capture.howToAllow}';

/// The icon colour of the checklist row carrying [label].
///
/// Scoped to the row: a ready camera and a recorded game both draw a green
/// check, so `find.byIcon` alone matches more than one.
Color _rowIconColor(WidgetTester tester, String label) {
  final row = find
      .ancestor(of: find.text(label), matching: find.byType(Row))
      .first;

  return tester
      .widget<Icon>(find.descendant(of: row, matching: find.byType(Icon)).first)
      .color!;
}

void main() {
  group('gating', () {
    testWidgets('a spectator never sees the players-only card', (tester) async {
      await _pump(tester, gameState: _waitingGame(isSpectator: true));

      expect(find.text(_l10n.title), findsNothing);
    });

    testWidgets('a started game closes the room', (tester) async {
      await _pump(tester, gameState: _waitingGame(status: .started));

      expect(find.text(_l10n.title), findsNothing);
    });
  });

  group('invite link', () {
    testWidgets('points at the current origin, not a hardcoded domain', (
      tester,
    ) async {
      await _pump(tester);

      // Off the web `Uri.base` is a file path, so the canonical site stands in;
      // what matters is that the id is the whole link — it is already an
      // eight-character code, so there is nothing to shorten.
      expect(find.text('playchess2earn.com/$_gameId'), findsOneWidget);
    });

    testWidgets('copying flips to Copied and falls back on its own', (
      tester,
    ) async {
      await _pump(tester);
      await tester.tap(find.text(_l10n.copy));
      await tester.pump();

      expect(find.text(_l10n.copied), findsOneWidget);

      await tester.pump(const Duration(milliseconds: 1700));

      expect(find.text(_l10n.copy), findsOneWidget);
    });

    testWidgets('offers a share affordance beside copying', (tester) async {
      await _pump(tester);

      expect(find.byIcon(Icons.ios_share), findsOneWidget);
    });
  });

  group('readiness checklist', () {
    testWidgets(
      'a Full table whose grant is held says camera & mic ready and screen capture allowed',
      (tester) async {
        await _pump(tester, isHeld: true);

        expect(find.text(_l10n.cameraReady), findsOneWidget);
        expect(find.text(_l10n.screenReady), findsOneWidget);
        expect(_rowIconColor(tester, _l10n.cameraReady), Palette.green);
        expect(_rowIconColor(tester, _l10n.screenReady), Palette.green);
        expect(find.text(_l10n.shareAgain), findsNothing);
      },
    );

    testWidgets(
      'a Full table on a device without a screen says the screen cannot be shared',
      (tester) async {
        await _pump(
          tester,
          devices: FakeCaptureDevices(isScreenCaptureSupported: false),
          isHeld: true,
        );

        expect(find.text(_l10n.cameraReady), findsOneWidget);
        expect(find.text(_l10n.screenUnavailable), findsOneWidget);
        expect(find.text(_l10n.screenReady), findsNothing);
        // A note about the device, not a fault to fix: drawn muted.
        expect(
          _rowIconColor(tester, _l10n.screenUnavailable),
          Palette.inkFaint,
        );
      },
    );

    testWidgets('a Full table after a reload offers to share again', (
      tester,
    ) async {
      // A reload let the click's tracks go: nothing is held for this table.
      final app = await _pump(tester);

      expect(find.text(_l10n.captureMissing), findsOneWidget);
      expect(find.text(_l10n.captureMissingHint), findsOneWidget);
      expect(find.text(_l10n.shareAgain), findsOneWidget);
      expect(_rowIconColor(tester, _l10n.captureMissing), Palette.red);
      expect(find.text(_l10n.cameraReady), findsNothing);

      // Offering is not asking: the browser hears nothing until the click.
      expect(app.devices.asked, isEmpty);
    });

    testWidgets(
      'a device without a screen, after a reload, names the camera and the mic alone',
      (tester) async {
        await _pump(
          tester,
          devices: FakeCaptureDevices(isScreenCaptureSupported: false),
        );

        expect(find.text(_l10n.captureMissingNoScreen), findsOneWidget);
        expect(find.text(_l10n.captureMissing), findsNothing);
        expect(find.text(_l10n.shareAgain), findsOneWidget);
      },
    );

    testWidgets('a grant held for another table does not make this one ready', (
      tester,
    ) async {
      final app = await _pump(tester);
      final grants = app.container.read(captureGrantProvider.notifier);

      await grants.request();
      grants.holdFor(const .waiting('another'));
      await tester.pump();

      expect(find.text(_l10n.captureMissing), findsOneWidget);
      expect(find.text(_l10n.cameraReady), findsNothing);
    });

    testWidgets(
      'sharing again asks in the click and holds the grant for this table',
      (tester) async {
        final app = await _pump(tester);

        await _shareAgain(tester);

        expect(app.devices.asked, [
          CaptureSource.screen,
          CaptureSource.camera,
          CaptureSource.microphone,
        ]);
        expect(app.grant?.seat, const CaptureSeat.waiting(_gameId));
        expect(find.text(_l10n.cameraReady), findsOneWidget);
        expect(find.text(_l10n.screenReady), findsOneWidget);
        expect(find.text(_l10n.shareAgain), findsNothing);
      },
    );

    testWidgets('sharing again refused says which source and how', (
      tester,
    ) async {
      final app = await _pump(
        tester,
        devices: FakeCaptureDevices(isCameraGranted: false),
      );

      await _shareAgain(tester);

      expect(find.text(_requires(_capture.sourceCamera)), findsOneWidget);
      expect(find.text(_l10n.shareAgain), findsOneWidget);
      expect(app.grant, isNull);
    });

    testWidgets('an Off table never turns a device on', (tester) async {
      final app = await _pump(
        tester,
        gameState: _waitingGame(isRecordable: false),
      );

      expect(app.devices.asked, isEmpty);
      expect(find.text(_l10n.recordingOff), findsOneWidget);
      expect(find.text(_l10n.cameraReady), findsNothing);
      expect(find.text(_l10n.screenReady), findsNothing);
      expect(find.text(_l10n.captureMissing), findsNothing);
      expect(find.text(_l10n.shareAgain), findsNothing);
    });

    testWidgets('the recording line follows the table, not a constant', (
      tester,
    ) async {
      await _pump(tester, isHeld: true);

      expect(find.text(_l10n.recordingReady), findsOneWidget);
      expect(find.text(_l10n.recordingOff), findsNothing);
    });

    testWidgets('an unrecorded game says so rather than hiding the row', (
      tester,
    ) async {
      await _pump(tester, gameState: _waitingGame(isRecordable: false));

      expect(find.text(_l10n.recordingOff), findsOneWidget);
      expect(find.text(_l10n.recordingReady), findsNothing);
    });
  });

  group('spectators line', () {
    testWidgets('an empty table keeps the mockup note', (tester) async {
      await _pump(tester);

      expect(find.text(_l10n.spectatorsNote), findsOneWidget);
    });

    testWidgets('people watching are counted rather than alluded to', (
      tester,
    ) async {
      await _pump(tester, spectatorCount: 3);

      expect(find.text(_l10n.spectatorsWatching(count: 3)), findsOneWidget);
      expect(find.text(_l10n.spectatorsNote), findsNothing);
    });
  });

  group('matchmaking line', () {
    testWidgets('names the seated player rating', (tester) async {
      await _pump(tester);

      expect(find.textContaining('1163'), findsOneWidget);
    });

    testWidgets('an unrated player gets no invented number', (tester) async {
      // It used to fall back to a literal 1500 — a rating the matchmaker is
      // not using, on the one card whose job is to be honest about matching.
      await _pump(tester, gameState: _waitingGame(rating: null));

      expect(find.text(_l10n.matchingUnrated), findsOneWidget);
      expect(find.textContaining('1500'), findsNothing);
    });
  });
}
