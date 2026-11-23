import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/analysis/application/providers.dart';
import 'package:playchess2earn/src/features/analysis/domain/entities/game_analysis.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_audience.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_presence.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/game_status.dart';
import 'package:playchess2earn/src/features/game/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/game/presentation/pages/game_page.dart';
import 'package:playchess2earn/src/features/recording/application/recording_room.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

import '../../support/quiet_coach.dart';
import 'support/game_page_harness.dart';

const _gameId = 'g1';

/// The game feed without a socket behind it.
class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

/// The analysis without its polling REST call: a finished game mounts the
/// analysis panel, and the layout is what is under test.
class _StubGameAnalysisFeed extends GameAnalysisFeed {
  @override
  Stream<GameAnalysis> build(String gameId, int round) => const Stream.empty();
}

/// No REST snapshot, no STOMP — the layout is what is under test.
class _StubSpectatorsFeed extends SpectatorsFeed {
  @override
  Stream<GameAudience> build(String gameId) =>
      Stream.value(const GameAudience());
}

GameState _liveGame({
  bool isRecordable = true,
  GameStatus status = GameStatus.inProgress,
  bool isSpectator = false,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  timersUpdatedAt: DateTime.now(),
  ownSide: .white,
  currentSide: .white,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: const Duration(minutes: 5),
  blackPlayerTime: const Duration(minutes: 5),
  status: status,
  isSpectator: isSpectator,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    recordable: isRecordable,
    bet: Money.fromNum(10, isoCode: 'USDT'),
  ),
);

Future<void> _pumpAt(
  WidgetTester tester,
  double width, {
  bool isRecordable = true,
  GameStatus status = GameStatus.inProgress,
  bool isSpectator = false,
}) async {
  tester.view.physicalSize = Size(width, 1400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  // A player's recorded game reads what they are not sharing from its room,
  // even with no seats to draw tiles for.
  final room = await roomOutsideFakeClock(tester);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ...quietCoachOverrides(_gameId),
        currentUserProvider.overrideWith((ref) async => null),
        recordingRoomProvider(
          _gameId,
        ).overrideWith(() => FakeRecordingRoom(room)),
        gameStateFeedProvider(_gameId).overrideWith(
          () => _StubGameStateFeed(
            _liveGame(
              isRecordable: isRecordable,
              status: status,
              isSpectator: isSpectator,
            ),
          ),
        ),
        gamePresenceFeedProvider(_gameId).overrideWith(
          (ref) => Stream.value(const GamePresence(gameId: _gameId)),
        ),
        spectatorsFeedProvider(
          _gameId,
        ).overrideWith(() => _StubSpectatorsFeed()),
        // A finished game mounts the analysis, which would otherwise reach for
        // the rounds endpoint over a real Dio.
        gameRoundsProvider(_gameId).overrideWith((ref) async => const []),
        gameAnalysisFeedProvider(
          _gameId,
          0,
        ).overrideWith(() => _StubGameAnalysisFeed()),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: GamePage(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('the phone keeps the moves with the board', (tester) async {
    // They used to live under the chat tab, so resigning meant leaving the
    // board — the mockup puts a compact move bar under it instead.
    await _pumpAt(tester, 390);

    expect(find.byType(MoveBarBlock), findsOneWidget);
    expect(find.byType(HistoryBlock), findsNothing);
    expect(find.byType(ChatBlock), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the phone fits at its narrowest', (tester) async {
    await _pumpAt(tester, 320);

    expect(tester.takeException(), isNull);
  });

  testWidgets('a tablet gets the rail, with the moves folded into one row', (
    tester,
  ) async {
    await _pumpAt(tester, 834);

    expect(find.byType(MoveBarBlock), findsNothing);
    expect(find.byType(MovesCollapsible), findsOneWidget);
    expect(find.byType(HistoryBlock), findsNothing);
    expect(find.byType(ChatBlock), findsOneWidget);
    // The standalone video panel is desktop-only; on a tablet the camera
    // tiles live inside the info bar.
    expect(find.byType(VideoBlock), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a laptop keeps the rail rather than squeezing three columns', (
    tester,
  ) async {
    // One past the desktop rung used to reach the three-column grid: two
    // 300px rails and the wide info bar overflowed it by 133px, and the board
    // came out narrower than the tablet tier's. The grid waits for `wide`.
    await _pumpAt(tester, Breakpoints.desktop + 1);

    expect(find.byType(VideoBlock), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a desktop gets three columns, video panel included', (
    tester,
  ) async {
    // The video panel's LiveKit room is not a layout question, and standing
    // one up in a widget test buys nothing — the panel's own slot is.
    await _pumpAt(tester, Breakpoints.wide + 1, isRecordable: false);

    expect(find.byType(VideoBlock), findsOneWidget);
    expect(find.byType(HistoryBlock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a game nobody records shows no recording chip at all', (
    tester,
  ) async {
    await _pumpAt(tester, 1440, isRecordable: false);

    expect(find.byType(RecModeChip), findsNothing);
  });

  testWidgets('a visitor to an open table gets the spectators panel', (
    tester,
  ) async {
    // The page picked the waiting room whenever the table was open, and the
    // waiting room renders nothing for anyone but a player — so a visitor got
    // an empty slot where a panel belongs.
    await _pumpAt(
      tester,
      1440,
      isRecordable: false,
      status: GameStatus.waitingForOpponent,
      isSpectator: true,
    );

    expect(find.byType(WaitingRoomBlock), findsNothing);
    expect(find.byType(SpectatorsBlock), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the player whose table it is still gets the waiting room', (
    tester,
  ) async {
    await _pumpAt(
      tester,
      1440,
      isRecordable: false,
      status: GameStatus.waitingForOpponent,
    );

    expect(find.byType(WaitingRoomBlock), findsOneWidget);
    expect(find.byType(SpectatorsBlock), findsNothing);
  });

  testWidgets('an open table can be closed from a phone', (tester) async {
    // The cancel control only ever reached the wide info bar, so on a phone
    // the only way out of an open table was the browser's back button — with
    // the stake already in escrow.
    await _pumpAt(
      tester,
      390,
      isRecordable: false,
      status: GameStatus.waitingForOpponent,
    );

    expect(
      find.text(AppLocale.en.buildSync().game.infoBar.cancel),
      findsOneWidget,
    );
    expect(tester.takeException(), isNull);
  });

  testWidgets('the phone tab stops calling the finished board a game', (
    tester,
  ) async {
    final tabs = AppLocale.en.buildSync().game.tabs;

    await _pumpAt(tester, 390, isRecordable: false, status: .drawn);

    expect(find.text(tabs.analysis), findsOneWidget);
    expect(find.text(tabs.game), findsNothing);
  });

  testWidgets('the phone seats the players around the board', (tester) async {
    await _pumpAt(tester, 390);

    // Opponent over the board, you under it — the mockup's shape, and the reason
    // the compact bar drops its own player rows at this width.
    final strips = find.byType(BoardPlayerStrip);
    expect(strips, findsNWidgets(2));

    final board = tester.getCenter(find.byType(BoardBlock)).dy;
    expect(tester.getCenter(strips.at(0)).dy, lessThan(board));
    expect(tester.getCenter(strips.at(1)).dy, greaterThan(board));
  });

  testWidgets('a tablet seats the players around the board', (tester) async {
    // The bar used to carry them, which with their clocks stacked it into
    // five rows over the board (EG-799).
    await _pumpAt(tester, 834);

    expect(find.byType(BoardPlayerStrip), findsNWidgets(2));
  });
}
