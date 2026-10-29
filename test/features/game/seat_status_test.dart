import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:livekit_client/livekit_client.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/info_bar_block.dart';
import 'package:playchess2earn/src/features/recording/application/capture_grant.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';
import 'support/game_page_harness.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game.infoBar;

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience());
}

GameState _waitingGame({
  GameSide ownSide = GameSide.white,
  bool isRecordable = true,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: ownSide,
  currentSide: .white,
  whitePlayerTime: const Duration(minutes: 30),
  blackPlayerTime: const Duration(minutes: 30),
  status: .waitingForOpponent,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    id: _gameId,
    timeLimit: .limited,
    recordable: isRecordable,
    bet: Money.fromNum(10, isoCode: 'USDT'),
    whitePlayer: ownSide == .white
        ? const User(id: 1, nickname: 'you', rating: 1163)
        : null,
    blackPlayer: ownSide == .black
        ? const User(id: 1, nickname: 'you', rating: 1163)
        : null,
  ),
);

/// Pumps [child] over a waiting table; [isHeld] first asks for a grant and
/// holds it for this table, as the click that created it does. A child that
/// draws a recorded table's camera tiles needs a [room] behind them.
Future<void> _pump(
  WidgetTester tester, {
  GameSide ownSide = GameSide.white,
  bool isRecordable = true,
  bool isHeld = true,
  double width = 1440,
  Widget child = const InfoBarBlock(gameId: _gameId),
  Room? room,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        gameStateFeedProvider(_gameId).overrideWith(
          () => _StubGameStateFeed(
            _waitingGame(ownSide: ownSide, isRecordable: isRecordable),
          ),
        ),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(
          _gameId,
        ).overrideWith(() => _StubSpectatorsFeed()),
        captureDevicesRepositoryProvider.overrideWithValue(
          FakeCaptureDevices(),
        ),
        if (room != null)
          recordingRoomProvider(
            _gameId,
          ).overrideWith(() => FakeRecordingRoom(room)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: child),
        ),
      ),
    ),
  );

  await tester.pump();

  final container = ProviderScope.containerOf(
    tester.element(find.byType(Scaffold).first),
  );

  // Listened for the whole test, as bootstrap keeps it in the app.
  container.listen(captureGrantProvider, (_, _) {});

  if (isHeld) {
    final grants = container.read(captureGrantProvider.notifier);

    await grants.request();
    grants.holdFor(const .waiting(_gameId));
  }

  await tester.pump();
  await tester.pump();
}

/// The colour the seat tag draws [label] in.
Color? _tagColor(WidgetTester tester, String label) =>
    tester.widget<Text>(find.text(label.toUpperCase())).style?.color;

void main() {
  // The tag used to be a constant green ✓ READY drawn whenever the phase was
  // "waiting", pinned to the White seat. It now reads the capture the click
  // that created the table granted: nothing is probed any more.
  testWidgets('a Full seat whose grant is held reads ready', (tester) async {
    await _pump(tester);

    expect(find.text(_l10n.ready.toUpperCase()), findsOneWidget);
    expect(_tagColor(tester, _l10n.ready), Palette.green);
    expect(find.text(_l10n.notShared.toUpperCase()), findsNothing);
  });

  testWidgets('a Full seat without a grant reads not shared', (tester) async {
    // A reload let the click's tracks go.
    await _pump(tester, isHeld: false);

    expect(find.text(_l10n.ready.toUpperCase()), findsNothing);
    expect(find.text(_l10n.notShared.toUpperCase()), findsOneWidget);
    expect(_tagColor(tester, _l10n.notShared), Palette.red);
  });

  testWidgets('an Off seat carries no readiness tag', (tester) async {
    await _pump(tester, isRecordable: false, isHeld: false);

    expect(find.text(_l10n.ready.toUpperCase()), findsNothing);
    expect(find.text(_l10n.notShared.toUpperCase()), findsNothing);
  });

  testWidgets('a creator who took black gets the tag on their own seat', (
    tester,
  ) async {
    // It was hardcoded to White, so this drew "ready" on the empty seat
    // opposite the only player at the table.
    await _pump(tester, ownSide: .black);

    expect(find.text(_l10n.ready.toUpperCase()), findsOneWidget);
  });

  // A rating chip and a status word sit beside each other in half a phone's
  // width; the wide bar already scales its tag down. On a phone the seat itself
  // has moved out of the bar and around the board, so that is where the narrow
  // row now is.
  testWidgets('a phone-width seat scales the tag rather than overflowing', (
    tester,
  ) async {
    const phoneWidth = 390.0;

    // A recorded table's strip draws its camera tile beside the seat.
    final room = await roomOutsideFakeClock(tester);

    await _pump(
      tester,
      width: phoneWidth,
      child: const BoardPlayerStrip(gameId: _gameId, side: GameSide.white),
      room: room,
    );

    // The tag itself must not be what breaks the row: it scales down inside a
    // FittedBox, so it never asks the row for more than the seat can give.
    final tag = find.ancestor(
      of: find.text(_l10n.ready.toUpperCase()),
      matching: find.byType(FittedBox),
    );

    expect(tag, findsWidgets);
    expect(tester.getSize(tag.first).width, lessThan(phoneWidth / 2));
    expect(tester.takeException(), isNull);
  });

  testWidgets('only the seat with a player in it carries a tag', (
    tester,
  ) async {
    await _pump(tester);

    // The other seat is still empty; it gets the waiting placeholder, not a
    // verdict about devices nothing here can see.
    expect(find.text(_l10n.ready.toUpperCase()), findsOneWidget);
    expect(find.text(_l10n.notShared.toUpperCase()), findsNothing);
  });

  testWidgets('the phone bar leaves the seats to the board', (tester) async {
    // Drawn around the board instead, so rendering them here as well would put
    // both players on screen twice.
    await _pump(tester, width: 390);

    expect(find.text(_l10n.ready.toUpperCase()), findsNothing);
  });
}
