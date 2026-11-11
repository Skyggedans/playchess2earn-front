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
import 'package:patrol_finders/patrol_finders.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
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

import '../../support/patrol_config.dart';

const _gameId = 'g1';
final _l10n = AppLocale.en.buildSync().game.controls;
final _confirmationL10n = AppLocale.en.buildSync().game.gameControls;
final _commonL10n = AppLocale.en.buildSync().common;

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
  int offerRevertMoveCalls = 0;
  int acceptRevertMoveCalls = 0;
  int declineRevertMoveCalls = 0;
  int resignCalls = 0;

  @override
  void addTime({int? round}) => addTimeCalls++;

  @override
  void offerRevertMove({int? round}) => offerRevertMoveCalls++;

  @override
  void acceptRevertMove({String? offerId, int? round}) =>
      acceptRevertMoveCalls++;

  @override
  void declineRevertMove({String? offerId, int? round}) =>
      declineRevertMoveCalls++;

  @override
  void resign({int? round}) => resignCalls++;
}

GameState _game({
  GameTimeLimit timeLimit = GameTimeLimit.limited,
  GameStatus status = GameStatus.inProgress,
  int fullMoves = 4,
  String? offerNickname,
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  status: status,
  offerNickname: offerNickname,
  ownSide: .white,
  isSpectator: false,
  fullMoves: fullMoves,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: const Duration(seconds: 300),
  blackPlayerTime: const Duration(seconds: 200),
  lobbyGame: Game.defaults().copyWith(
    timeLimit: timeLimit,
    // A free board: a takeback and a gift of time are a casual game's, and
    // a staked one offers neither (GR-INTER-22).
    bet: Money.parse('0', isoCode: 'USDT'),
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
      // A new scope per pump: a test that pumps a second board would otherwise
      // update the first scope in place, and a scope keeps the overrides it
      // was born with — the second board never reached the widget.
      key: UniqueKey(),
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

  group('the e2e keys', () {
    testWidgets('sit on the take-back arrow, its Send and the half button', (
      tester,
    ) async {
      await _pump(tester, _game(), commands: _RecordingCommands());

      expect(find.byKey(E2eKeys.gameTakeback), findsOneWidget);
      expect(find.byKey(E2eKeys.gameOfferDraw), findsOneWidget);
      expect(find.byKey(E2eKeys.gameTakebackConfirm), findsNothing);

      await tester.tap(find.byKey(E2eKeys.gameTakeback));
      await tester.pump();

      expect(find.byKey(E2eKeys.gameTakebackConfirm), findsOneWidget);
    });

    testWidgets('sit on the abort cross only before both have moved', (
      tester,
    ) async {
      await _pump(tester, _game(fullMoves: 1), commands: _RecordingCommands());

      expect(find.byKey(E2eKeys.gameAbort), findsOneWidget);

      await _pump(tester, _game(), commands: _RecordingCommands());

      expect(find.byKey(E2eKeys.gameAbort), findsNothing);
    });
  });

  group('the take-back button', () {
    testWidgets('asks first, and Send sends the request', (tester) async {
      final commands = _RecordingCommands();

      await _pump(tester, _game(), commands: commands);
      await tester.tap(find.byIcon(Icons.reply));
      await tester.pump();

      expect(find.text(_confirmationL10n.offerRevertMove), findsOneWidget);
      expect(commands.offerRevertMoveCalls, 0);

      await tester.tap(find.text(_commonL10n.send));
      await tester.pump();

      expect(commands.offerRevertMoveCalls, 1);
      expect(find.byIcon(Icons.reply), findsOneWidget);
    });

    testWidgets('Cancel sends nothing', (tester) async {
      final commands = _RecordingCommands();

      await _pump(tester, _game(), commands: commands);
      await tester.tap(find.byIcon(Icons.reply));
      await tester.pump();
      await tester.tap(find.text(_commonL10n.cancel));
      await tester.pump();

      expect(commands.offerRevertMoveCalls, 0);
      expect(find.text(_confirmationL10n.offerRevertMove), findsNothing);
      expect(find.byIcon(Icons.reply), findsOneWidget);
    });
  });

  group("the opponent's take-back request", () {
    testWidgets('is granted with Accept', (tester) async {
      final commands = _RecordingCommands();

      await _pump(
        tester,
        _game(status: .revertMoveOffered, offerNickname: 'qwerty56'),
        commands: commands,
      );

      expect(
        find.text(_confirmationL10n.revertMoveOfferReceived),
        findsOneWidget,
      );

      await tester.tap(find.text(_commonL10n.accept));
      await tester.pump();

      expect(commands.acceptRevertMoveCalls, 1);
      expect(commands.declineRevertMoveCalls, 0);
    });

    testWidgets('is refused with Decline', (tester) async {
      final commands = _RecordingCommands();

      await _pump(
        tester,
        _game(status: .revertMoveOffered, offerNickname: 'qwerty56'),
        commands: commands,
      );
      await tester.tap(find.text(_commonL10n.decline));
      await tester.pump();

      expect(commands.declineRevertMoveCalls, 1);
      expect(commands.acceptRevertMoveCalls, 0);
    });

    testWidgets('is not put to its own sender', (tester) async {
      await _pump(
        tester,
        _game(status: .revertMoveOffered, offerNickname: 'you'),
        commands: _RecordingCommands(),
      );

      expect(
        find.text(_confirmationL10n.revertMoveOfferReceived),
        findsNothing,
      );
      expect(find.text(_commonL10n.accept), findsNothing);
    });
  });

  group('the flag', () {
    testWidgets('the flag and its Send carry the keys the e2e test drives', (
      tester,
    ) async {
      final commands = _RecordingCommands();

      await _pump(tester, _game(), commands: commands);

      expect(
        find.descendant(
          of: find.byKey(E2eKeys.gameResign),
          matching: find.byIcon(Icons.flag),
        ),
        findsOneWidget,
      );
      expect(find.byKey(E2eKeys.gameResignConfirm), findsNothing);

      await tester.tap(find.byKey(E2eKeys.gameResign));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byKey(E2eKeys.gameResignConfirm),
          matching: find.text(_commonL10n.send),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(E2eKeys.gameResignConfirm));
      await tester.pump();

      expect(commands.resignCalls, 1);
    });

    // The recipe `E2eKeys` hands the Patrol e2e test, run as written: on the
    // game page every action is taken with `SettlePolicy.noSettle`.
    testWidgets('the e2e recipe resigns: flag, then Send, without settling', (
      tester,
    ) async {
      final commands = _RecordingCommands();
      final $ = PatrolTester(
        tester: tester,
        config: const PatrolTesterConfig(settlePolicy: .noSettle),
      );

      await _pump(tester, _game(), commands: commands);
      await $(E2eKeys.gameResign).tap();
      await $(E2eKeys.gameResignConfirm).tap();

      expect(commands.resignCalls, 1);
    });

    // Why the recipe says so: settling after the flag pumps through the
    // confirmation's five-second countdown, which withdraws it, so there is
    // no Send left to tap.
    testWidgets('settling after the flag outlives the confirmation', (
      tester,
    ) async {
      final commands = _RecordingCommands();
      final $ = PatrolTester(tester: tester, config: patrolConfig);

      await _pump(tester, _game(), commands: commands);
      await $(E2eKeys.gameResign).tap();

      expect($(E2eKeys.gameResignConfirm), findsNothing);
      expect(commands.resignCalls, 0);
    });

    testWidgets('asks first, and Send resigns', (tester) async {
      final commands = _RecordingCommands();

      await _pump(tester, _game(), commands: commands);
      await tester.tap(find.byIcon(Icons.flag));
      await tester.pump();

      expect(find.text(_confirmationL10n.resign), findsOneWidget);
      expect(commands.resignCalls, 0);

      await tester.tap(find.text(_commonL10n.send));
      await tester.pump();

      expect(commands.resignCalls, 1);
    });

    testWidgets(
      'GR-INTER-15: the abort is not offered once both have moved, takeback or not',
      (tester) async {
        // The server aborts only a board with fewer than two plies on it; a
        // takeback that leaves more does not reopen the abort — the status
        // alone used to, and a losing player could void a staked game
        // instead of losing it.
        await _pump(
          tester,
          _game(status: .moveReverted, fullMoves: 4),
          commands: _RecordingCommands(),
        );

        expect(find.byIcon(Icons.clear), findsNothing);
        expect(_flagButton(tester).onPressed, isNotNull);

        await _pump(
          tester,
          _game(status: .moveReverted, fullMoves: 1),
          commands: _RecordingCommands(),
        );

        expect(find.byIcon(Icons.clear), findsOneWidget);
        expect(_flagButton(tester).onPressed, isNull);
      },
    );

    testWidgets('GR-INTER-14: the flag stays offered while an offer stands', (
      tester,
    ) async {
      // The server takes a resignation on any board under way — over a draw
      // offer, over a takeback request its sender cannot withdraw, after a
      // takeback — and the offer falls with it; hiding the flag would leave
      // the player behind an offer they can do nothing about.
      final boards = [
        _game(status: .drawOffered, offerNickname: 'you'),
        _game(status: .drawOffered, offerNickname: 'qwerty56'),
        _game(status: .revertMoveOffered, offerNickname: 'you'),
        _game(status: .moveReverted),
      ];

      for (final board in boards) {
        await _pump(tester, board, commands: _RecordingCommands());

        expect(
          _flagButton(tester).onPressed,
          isNotNull,
          reason: '${board.status} with offer by ${board.offerNickname}',
        );
      }
    });
  });
}

TextButton _addTimeButton(WidgetTester tester) => tester.widget<TextButton>(
  find.ancestor(
    of: find.text(_l10n.addTime),
    matching: find.byType(TextButton),
  ),
);

IconButton _flagButton(WidgetTester tester) => tester.widget<IconButton>(
  find.ancestor(of: find.byIcon(Icons.flag), matching: find.byType(IconButton)),
);
