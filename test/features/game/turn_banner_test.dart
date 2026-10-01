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
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/turn_banner.dart';

const _gameId = 'g1';
final _l10n = AppLocale.en.buildSync().game.turnBanner;

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

GameState _state({
  required GameStatus status,
  GameSide? currentSide,
  GameSide? ownSide = GameSide.white,
  int fullMoves = 1,
  DateTime? firstMoveDueAt,
  Duration? firstMoveWindow = const Duration(seconds: 30),
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  status: status,
  currentSide: currentSide,
  ownSide: ownSide,
  isSpectator: ownSide == null,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  fullMoves: fullMoves,
  firstMoveDueAt: firstMoveDueAt,
  firstMoveWindow: firstMoveWindow,
);

/// The banner's text, whatever it says.
String _banner(WidgetTester tester) =>
    tester.widget<Text>(find.byType(Text)).data ?? '';

Future<void> _pump(WidgetTester tester, GameState gameState) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: TurnBanner(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump();
}

void main() {
  testWidgets('your own move pulses', (tester) async {
    await _pump(tester, _state(status: .inProgress, currentSide: .white));

    expect(find.text(_l10n.yourMove), findsOneWidget);
    expect(find.byType(PulsingDot), findsOneWidget);
  });

  testWidgets('the opponent thinking is named and quiet', (tester) async {
    await _pump(tester, _state(status: .inProgress, currentSide: .black));

    expect(find.text(_l10n.thinking(nickname: 'qwerty56')), findsOneWidget);
    expect(find.byType(PulsingDot), findsNothing);
  });

  testWidgets('a spectator is told whose move it is, not that it is theirs', (
    tester,
  ) async {
    await _pump(
      tester,
      _state(status: .inProgress, currentSide: .white, ownSide: null),
    );

    expect(find.text(_l10n.spectating(nickname: 'you')), findsOneWidget);
  });

  testWidgets('a finished board has no move to announce', (tester) async {
    await _pump(tester, _state(status: .resigned, currentSide: .white));

    expect(find.byType(Container), findsNothing);
  });

  testWidgets('a table still waiting says nothing', (tester) async {
    await _pump(tester, _state(status: .waitingForOpponent));

    expect(find.byType(Container), findsNothing);
  });

  group('before both sides have moved', () {
    testWidgets(
      'GR-CLOCK-08: counts down to the first move that is due, never from more than the window',
      (tester) async {
        // A deadline ten minutes out — a device clock that is behind — still
        // shows no more than the window the server keeps.
        await _pump(
          tester,
          _state(
            status: .started,
            currentSide: .white,
            firstMoveDueAt: DateTime.now().add(const Duration(minutes: 10)),
          ),
        );

        expect(_banner(tester), _l10n.yourFirstMove(time: '0:30'));
        expect(find.byType(PulsingDot), findsOneWidget);
      },
    );

    testWidgets(
      "the opponent's first move is counted down for this player too",
      (tester) async {
        await _pump(
          tester,
          _state(
            status: .started,
            currentSide: .black,
            firstMoveDueAt: DateTime.now().add(const Duration(seconds: 12)),
          ),
        );

        expect(
          _banner(tester),
          anyOf(_theirFirstMove('0:12'), _theirFirstMove('0:11')),
        );
        expect(find.byType(PulsingDot), findsNothing);
      },
    );

    testWidgets('the countdown goes on as the seconds pass', (tester) async {
      await _pump(
        tester,
        _state(
          status: .started,
          currentSide: .white,
          firstMoveDueAt: DateTime.now().add(const Duration(seconds: 3)),
        ),
      );

      // The reading is the wall clock's; the test waits for it for real.
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 1100)),
      );
      await tester.pump(const Duration(milliseconds: 300));

      expect(
        _banner(tester),
        anyOf(
          _l10n.yourFirstMove(time: '0:02'),
          _l10n.yourFirstMove(time: '0:01'),
        ),
      );
    });

    testWidgets('once both sides have moved, the move is named as before', (
      tester,
    ) async {
      // The deadline is kept from the frame that named it; the ply count is
      // what ends the countdown.
      await _pump(
        tester,
        _state(
          status: .inProgress,
          currentSide: .white,
          fullMoves: 2,
          firstMoveDueAt: DateTime.now().add(const Duration(seconds: 20)),
        ),
      );

      expect(_banner(tester), _l10n.yourMove);
    });

    testWidgets('a board with no first move due names the move as before', (
      tester,
    ) async {
      await _pump(tester, _state(status: .started, currentSide: .white));

      expect(_banner(tester), _l10n.yourMove);
    });
  });
}

String _theirFirstMove(String time) =>
    _l10n.theirFirstMove(nickname: 'qwerty56', time: time);
