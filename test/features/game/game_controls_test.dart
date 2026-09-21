// The tests named `GR-…:` here pin rules of docs/game-rules.md — the
// game-rules contract. `flutter test --tags game-rules` runs the tagged files
// alone; a contract test may be extended, never deleted or weakened without
// the document changing in the same commit.
@Tags(['game-rules'])
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/domain/repositories/game_command_repository.dart';
import 'package:playchess2earn/src/features/game/domain/usecases/game_commands_use_case.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/game_controls.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _gameId = 'g1';
final _l10n = AppLocale.en.buildSync().game.controls;

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

/// A feed the test keeps pushing frames into, for what happens after a tap.
class _LiveGameStateFeed extends GameStateFeed {
  _LiveGameStateFeed(this._states);

  final Stream<GameState> _states;

  @override
  Stream<GameState> build(String gameId) => _states;
}

class _RecordingCommands extends Fake implements GameCommandRepository {
  int addTimeCalls = 0;

  @override
  void addTime() => addTimeCalls++;
}

GameState _game({
  GameTimeLimit timeLimit = GameTimeLimit.limited,
  GameStatus status = GameStatus.inProgress,
  int fullMoves = 4,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  status: status,
  ownSide: .white,
  isSpectator: false,
  fullMoves: fullMoves,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: const Duration(seconds: 300),
  blackPlayerTime: const Duration(seconds: 200),
  lobbyGame: Game.defaults().copyWith(
    timeLimit: timeLimit,
    bet: Money.parse('10', isoCode: 'USDT'),
  ),
);

Future<void> _pump(
  WidgetTester tester,
  GameState gameState, {
  Stream<GameState>? states,
  GameCommandRepository? commands,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameStateFeedProvider(_gameId).overrideWith(
          () => states == null
              ? _StubGameStateFeed(gameState)
              : _LiveGameStateFeed(states),
        ),
        if (commands != null)
          gameCommandsUseCaseProvider(_gameId).overrideWith(
            (ref) => GameCommandsUseCase(gameCommandRepository: commands),
          ),
        currentUserProvider.overrideWith(
          (ref) async => const User(id: 1, nickname: 'you', rating: 1500),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: GameControls(gameId: _gameId)),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

void main() {
  testWidgets('a board with a clock offers the fifteen seconds', (
    tester,
  ) async {
    await _pump(tester, _game());

    expect(find.text(_l10n.addTime), findsOneWidget);
  });

  testWidgets('an unlimited board has no clock to credit', (tester) async {
    await _pump(tester, _game(timeLimit: .unlimited));

    expect(find.text(_l10n.addTime), findsNothing);
  });

  testWidgets('nothing is generous before either side has committed a move', (
    tester,
  ) async {
    await _pump(tester, _game(fullMoves: 1));

    expect(_addTimeButton(tester).onPressed, isNull);
  });

  testWidgets('GR-CLOCK-05: +15 asks once per answer', (tester) async {
    // A gift of time is additive on the server — every delivered press
    // counts — so the client sends one per answer: after a tap the button
    // waits for the frame that carries the credited clock.
    final states = StreamController<GameState>.broadcast();
    final commands = _RecordingCommands();

    addTearDown(states.close);
    await _pump(tester, _game(), states: states.stream, commands: commands);
    states.add(_game());
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text(_l10n.addTime));
    await tester.pump();
    await tester.tap(find.text(_l10n.addTime));
    await tester.pump();

    expect(commands.addTimeCalls, 1);
    expect(_addTimeButton(tester).onPressed, isNull);

    // The opponent thinking: their clock comes down on every frame. That is
    // not the answer.
    states.add(_game().copyWith(blackPlayerTime: const Duration(seconds: 199)));
    await tester.pump();
    await tester.pump();

    expect(_addTimeButton(tester).onPressed, isNull);

    // The gift landed: the only thing that puts time back on their clock.
    states.add(_game().copyWith(blackPlayerTime: const Duration(seconds: 214)));
    await tester.pump();
    await tester.pump();

    expect(_addTimeButton(tester).onPressed, isNotNull);
  });

  testWidgets('the ask expires after three seconds', (tester) async {
    // A gift the server declines silently — past the per-round cap — leaves
    // the clocks as they were, so the button waits the answer out instead.
    final states = StreamController<GameState>.broadcast();
    final commands = _RecordingCommands();

    addTearDown(states.close);
    await _pump(tester, _game(), states: states.stream, commands: commands);
    states.add(_game());
    await tester.pump();
    await tester.pump();

    await tester.tap(find.text(_l10n.addTime));
    await tester.pump();

    expect(_addTimeButton(tester).onPressed, isNull);

    await tester.pump(const Duration(seconds: 2));

    expect(_addTimeButton(tester).onPressed, isNull);

    await tester.pump(const Duration(seconds: 1));

    expect(_addTimeButton(tester).onPressed, isNotNull);
  });
}

TextButton _addTimeButton(WidgetTester tester) => tester.widget<TextButton>(
  find.ancestor(
    of: find.text(_l10n.addTime),
    matching: find.byType(TextButton),
  ),
);
