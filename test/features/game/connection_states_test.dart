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
import 'package:money2/money2.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/game_connection.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/connection_lost_overlay.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/connection_restored_banner.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/opponent_back_banner.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/opponent_offline_banner.dart';

const _gameId = 'g1';

final _l10n = AppLocale.en.buildSync().game;

/// A connection state fixed for the test — the real notifier derives it from a
/// live socket.
class _StubGameConnection extends GameConnection {
  _StubGameConnection(this._state);

  final GameConnectionState _state;

  @override
  GameConnectionState build(String gameId) => _state;
}

/// The return notice latched to a fixed answer — the real notifier watches the
/// presence feed for the moment the opponent comes back.
class _StubOpponentBackNotice extends OpponentBackNotice {
  _StubOpponentBackNotice(this._isVisible);

  final bool _isVisible;

  @override
  bool build(String gameId) => _isVisible;
}

/// The game feed without a socket behind it.
class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

GameState _liveGame({
  Money? stake,
  Duration? grace = const Duration(seconds: 60),
  Duration ownClock = const Duration(minutes: 5),
  int? rakeBps = 500,
}) => GameState(
  settlementRakeBps: rakeBps,
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: ownClock,
  blackPlayerTime: const Duration(minutes: 5),
  disconnectGrace: grace,
  status: .inProgress,
  isSpectator: false,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: stake ?? Money.fromNum(10, isoCode: 'USDT'),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  required GameConnectionState connection,
  GameState? gameState,
  GamePresence? presence,
  bool isOpponentBack = false,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameConnectionProvider(
          _gameId,
        ).overrideWith(() => _StubGameConnection(connection)),
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState ?? _liveGame())),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) =>
              Stream.value(presence ?? const GamePresence(gameId: _gameId)),
        ),
        opponentBackNoticeProvider(
          _gameId,
        ).overrideWith(() => _StubOpponentBackNotice(isOpponentBack)),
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
}

void main() {
  group('connection lost overlay', () {
    testWidgets('counts down to the forfeit and says what is at stake', (
      tester,
    ) async {
      final droppedAt = DateTime.now().subtract(const Duration(seconds: 18));

      await _pump(
        tester,
        ConnectionLostOverlay(gameId: _gameId, gameState: _liveGame()),
        connection: GameConnectionState(
          isOnline: false,
          offlineSince: droppedAt,
        ),
      );

      expect(find.text(_l10n.connection.lost.title), findsOneWidget);
      // 60s grace, 18 already gone — the ring reads the remainder, and the
      // grace window is what it is counting to (the clock has 5 minutes). The
      // drop is stamped in wall time before the pump, so a loaded machine can
      // reach the first frame a second or two later: 0:42 down to 0:40.
      expect(find.textContaining(RegExp(r'^0:4[0-2]$')), findsOneWidget);
      expect(find.text(_l10n.connection.lost.untilForfeit), findsOneWidget);
      expect(find.text(_l10n.connection.lost.retryNow), findsOneWidget);
    });

    testWidgets('at zero it stops promising a reconnect', (tester) async {
      // The grace window has run out: the server is already settling the game,
      // and another "attempt 9, next retry in 3s" is the one thing the card
      // must not still be saying. The mirror line for the opponent's side has
      // always existed; this side simply never had one.
      final droppedAt = DateTime.now().subtract(const Duration(seconds: 61));

      await _pump(
        tester,
        ConnectionLostOverlay(gameId: _gameId, gameState: _liveGame()),
        connection: GameConnectionState(
          isOnline: false,
          offlineSince: droppedAt,
        ),
      );

      expect(find.text(_l10n.connection.lost.settling), findsOneWidget);
      expect(find.text(_l10n.connection.lost.retryNow), findsNothing);
    });

    testWidgets('counts to the flag when the clock runs out first', (
      tester,
    ) async {
      await _pump(
        tester,
        ConnectionLostOverlay(
          gameId: _gameId,
          gameState: _liveGame(ownClock: const Duration(seconds: 25)),
        ),
        connection: GameConnectionState(
          isOnline: false,
          offlineSince: DateTime.now(),
        ),
      );

      expect(find.text(_l10n.connection.lost.untilFlagFalls), findsOneWidget);
    });

    testWidgets('shows which reconnect attempt is running', (tester) async {
      // Two full retry intervals gone (plus a beat, so the boundary itself
      // isn't what is being measured) — the third attempt is in flight.
      final droppedAt = DateTime.now().subtract(
        GameConnectionState.retryInterval * 2 + const Duration(seconds: 1),
      );

      await _pump(
        tester,
        ConnectionLostOverlay(gameId: _gameId, gameState: _liveGame()),
        connection: GameConnectionState(
          isOnline: false,
          offlineSince: droppedAt,
        ),
      );

      // The seconds tick, so only the attempt number is asserted here.
      expect(find.textContaining('attempt 3'), findsOneWidget);
    });

    testWidgets('a casual game is told nothing is settled, without a stake', (
      tester,
    ) async {
      await _pump(
        tester,
        ConnectionLostOverlay(
          gameId: _gameId,
          gameState: _liveGame(stake: Money.fromNum(0, isoCode: 'USDT')),
        ),
        connection: GameConnectionState(
          isOnline: false,
          offlineSince: DateTime.now(),
        ),
      );

      expect(find.textContaining(_l10n.connection.lost.escrowCasual), findsOne);
      expect(
        find.textContaining(_l10n.connection.lost.escrowTail),
        findsNothing,
      );
    });
  });

  group('opponent offline banner', () {
    testWidgets('says the stake is safe and counts their window down', (
      tester,
    ) async {
      await _pump(
        tester,
        const OpponentOfflineBanner(gameId: _gameId),
        connection: const GameConnectionState(),
        presence: GamePresence(
          gameId: _gameId,
          isBlackOnline: false,
          forfeitDeadline: DateTime.now().add(const Duration(seconds: 38)),
        ),
      );

      expect(
        find.textContaining(
          _l10n.connection.opponentOffline.leadTail(opponent: 'qwerty56'),
        ),
        findsOneWidget,
      );
      // 5% of a 10 stake is 0.50, so a win credits 9.50.
      expect(find.textContaining('9.50'), findsOneWidget);
      expect(find.textContaining('0:38'), findsWidgets);
    });

    testWidgets('GR-PRES-06: the claim is locked until their window runs out', (
      tester,
    ) async {
      await _pump(
        tester,
        const OpponentOfflineBanner(gameId: _gameId),
        connection: const GameConnectionState(),
        presence: GamePresence(
          gameId: _gameId,
          isBlackOnline: false,
          forfeitDeadline: DateTime.now().add(const Duration(seconds: 38)),
        ),
      );

      expect(
        find.textContaining(_l10n.connection.opponentOffline.claimWin),
        findsNothing,
      );
      expect(find.textContaining('Claim available in'), findsOneWidget);
    });

    testWidgets('once the window is over the win can be claimed', (
      tester,
    ) async {
      await _pump(
        tester,
        const OpponentOfflineBanner(gameId: _gameId),
        connection: const GameConnectionState(),
        presence: GamePresence(
          gameId: _gameId,
          isBlackOnline: false,
          forfeitDeadline: DateTime.now().subtract(const Duration(seconds: 1)),
        ),
      );

      expect(
        find.text(_l10n.connection.opponentOffline.claimWin),
        findsOneWidget,
      );
      expect(
        find.textContaining(_l10n.connection.opponentOffline.settling),
        findsOneWidget,
      );
    });

    testWidgets('a whole table is not announced', (tester) async {
      await _pump(
        tester,
        const OpponentOfflineBanner(gameId: _gameId),
        connection: const GameConnectionState(),
      );

      expect(
        find.textContaining(_l10n.connection.opponentOffline.rule),
        findsNothing,
      );
    });

    testWidgets('stays hidden while this player is the one offline', (
      tester,
    ) async {
      await _pump(
        tester,
        const OpponentOfflineBanner(gameId: _gameId),
        connection: GameConnectionState(
          isOnline: false,
          offlineSince: DateTime.now(),
        ),
        presence: GamePresence(
          gameId: _gameId,
          isBlackOnline: false,
          forfeitDeadline: DateTime.now().add(const Duration(seconds: 38)),
        ),
      );

      expect(
        find.textContaining(_l10n.connection.opponentOffline.rule),
        findsNothing,
      );
    });
  });

  group('connection restored banner', () {
    testWidgets('is silent until there is something to announce', (
      tester,
    ) async {
      await _pump(
        tester,
        const ConnectionRestoredBanner(gameId: _gameId),
        connection: const GameConnectionState(),
      );

      expect(find.text(_l10n.connection.restored.gotIt), findsNothing);
    });

    testWidgets('reports the stake, the outage and what the clock now reads', (
      tester,
    ) async {
      await _pump(
        tester,
        const ConnectionRestoredBanner(gameId: _gameId),
        connection: const GameConnectionState(
          lastOfflineFor: Duration(seconds: 19),
          isRestoredNoticeVisible: true,
        ),
        gameState: _liveGame(ownClock: const Duration(minutes: 4, seconds: 35)),
      );

      expect(
        find.textContaining(_l10n.connection.restored.leadTail),
        findsOneWidget,
      );
      expect(find.textContaining('0:19'), findsOneWidget);
      expect(find.textContaining('4:35'), findsOneWidget);
      expect(find.text(_l10n.connection.restored.gotIt), findsOneWidget);
    });

    testWidgets('goes away once acknowledged', (tester) async {
      await _pump(
        tester,
        const ConnectionRestoredBanner(gameId: _gameId),
        connection: const GameConnectionState(
          lastOfflineFor: Duration(seconds: 19),
          isRestoredNoticeVisible: true,
        ),
      );

      await tester.tap(find.text(_l10n.connection.restored.gotIt));
      await tester.pump();

      expect(find.text(_l10n.connection.restored.gotIt), findsNothing);
    });
  });

  group('opponent back banner', () {
    testWidgets('says the opponent returned instead of just vanishing', (
      tester,
    ) async {
      await _pump(
        tester,
        const OpponentBackBanner(gameId: _gameId),
        connection: const GameConnectionState(),
        isOpponentBack: true,
      );

      expect(
        find.text(_l10n.connection.restored.opponentBack(opponent: 'qwerty56')),
        findsOneWidget,
      );
    });

    testWidgets('is absent when nobody has been away', (tester) async {
      await _pump(
        tester,
        const OpponentBackBanner(gameId: _gameId),
        connection: const GameConnectionState(),
      );

      expect(find.byType(GhostButton), findsNothing);
    });
  });
}
