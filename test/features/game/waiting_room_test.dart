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
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/domain/usecases/probe_media_devices_use_case.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _gameId = 'aZ9K2mQ7';

final _l10n = AppLocale.en.buildSync().game.waitingRoom;

/// Devices whose answers are declared by the test.
class _StubProbe implements ProbeMediaDevicesUseCase {
  const _StubProbe({this.isGranted = true});

  final bool isGranted;

  @override
  Future<CameraProbe> camera() async => (isGranted: isGranted, track: null);

  @override
  Future<MicrophoneProbe> microphone() async =>
      (isGranted: isGranted, track: null);
}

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

Future<void> _pump(
  WidgetTester tester, {
  GameState? gameState,
  ProbeMediaDevicesUseCase probe = const _StubProbe(),
  int spectatorCount = 0,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState ?? _waitingGame())),
        probeMediaDevicesUseCaseProvider.overrideWithValue(probe),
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
}

/// Lets the device probe resolve.
///
/// Not `pumpAndSettle`: the matchmaking spinner animates for as long as the
/// table is open, so nothing on this card ever settles.
Future<void> _probeSettles(WidgetTester tester) async {
  await tester.pump();
  await tester.pump();
  await tester.pump();
}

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
    testWidgets('asks the devices before claiming anything', (tester) async {
      await _pump(tester);

      expect(find.text(_l10n.cameraChecking), findsOneWidget);
      expect(find.text(_l10n.cameraReady), findsNothing);
    });

    testWidgets('a working camera and mic report ready', (tester) async {
      await _pump(tester);
      await _probeSettles(tester);

      expect(find.text(_l10n.cameraReady), findsOneWidget);
      expect(_rowIconColor(tester, _l10n.cameraReady), Palette.green);
    });

    testWidgets('a refused camera says so instead of claiming ready', (
      tester,
    ) async {
      await _pump(tester, probe: const _StubProbe(isGranted: false));
      await _probeSettles(tester);

      expect(find.text(_l10n.cameraDenied), findsOneWidget);
      expect(find.text(_l10n.cameraReady), findsNothing);
      expect(_rowIconColor(tester, _l10n.cameraDenied), Palette.red);
    });

    testWidgets('a refusal explains the way out and offers another go', (
      tester,
    ) async {
      await _pump(tester, probe: const _StubProbe(isGranted: false));
      await _probeSettles(tester);

      expect(find.text(_l10n.cameraDeniedHint), findsOneWidget);
      expect(find.text(_l10n.cameraRetry), findsOneWidget);
    });

    testWidgets('the recording line follows the table, not a constant', (
      tester,
    ) async {
      await _pump(tester);
      await _probeSettles(tester);

      expect(find.text(_l10n.recordingReady), findsOneWidget);
      expect(find.text(_l10n.recordingOff), findsNothing);
    });

    testWidgets('an unrecorded game says so rather than hiding the row', (
      tester,
    ) async {
      await _pump(tester, gameState: _waitingGame(isRecordable: false));
      await _probeSettles(tester);

      expect(find.text(_l10n.recordingOff), findsOneWidget);
      expect(find.text(_l10n.recordingReady), findsNothing);
    });
  });

  group('spectators line', () {
    testWidgets('an empty table keeps the mockup note', (tester) async {
      await _pump(tester);
      await _probeSettles(tester);

      expect(find.text(_l10n.spectatorsNote), findsOneWidget);
    });

    testWidgets('people watching are counted rather than alluded to', (
      tester,
    ) async {
      await _pump(tester, spectatorCount: 3);
      await _probeSettles(tester);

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
