import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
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

const _gameId = 'g1';
final _t = AppLocale.en.buildSync().game;

class _StubGameStateFeed extends GameStateFeed {
  _StubGameStateFeed(this._gameState);

  final GameState _gameState;

  @override
  Stream<GameState> build(String gameId) => Stream.value(_gameState);
}

class _RecordingCommands extends Fake implements GameCommandRepository {
  int abortCalls = 0;
  int addTimeCalls = 0;
  int offerDrawCalls = 0;
  int offerRevertMoveCalls = 0;
  int resignCalls = 0;

  @override
  void abort({int? round}) => abortCalls++;

  @override
  void addTime({int? round}) => addTimeCalls++;

  @override
  void offerDraw({int? round}) => offerDrawCalls++;

  @override
  void offerRevertMove({int? round}) => offerRevertMoveCalls++;

  @override
  void resign({int? round}) => resignCalls++;
}

GameState _game({
  GameTimeLimit timeLimit = .limited,
  GameStatus status = .inProgress,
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
    // A free board: a takeback and a gift of time are a casual game's, and
    // a staked one offers neither (GR-INTER-22).
    bet: Money.parse('0', isoCode: 'USDT'),
  ),
);

Future<_RecordingCommands> _pump(WidgetTester tester, GameState state) async {
  final commands = _RecordingCommands();

  tester.view.physicalSize = const Size(320, 800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(state)),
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
          home: const Scaffold(
            body: GameControls(gameId: _gameId, style: .menu),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();

  return commands;
}

Future<void> _openMenu(WidgetTester tester) async {
  await tester.tap(find.byKey(E2eKeys.gameMoreMenu));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('before both sides have moved the phase button aborts', (
    tester,
  ) async {
    final commands = await _pump(tester, _game(fullMoves: 1));

    expect(find.byKey(E2eKeys.gameResign), findsNothing);

    await tester.tap(find.byKey(E2eKeys.gameAbort));

    expect(commands.abortCalls, 1);
  });

  testWidgets('once both have moved it resigns, after a confirmation', (
    tester,
  ) async {
    final commands = await _pump(tester, _game());

    expect(find.byKey(E2eKeys.gameAbort), findsNothing);

    await tester.tap(find.byKey(E2eKeys.gameResign));
    await tester.pump();
    await tester.tap(find.byKey(E2eKeys.gameResignConfirm));

    expect(commands.resignCalls, 1);
  });

  testWidgets('the menu offers a draw, after a confirmation', (tester) async {
    final commands = await _pump(tester, _game());

    await _openMenu(tester);
    await tester.tap(find.byKey(E2eKeys.gameOfferDraw));

    // Long enough for the menu to animate away, well short of the
    // confirmation's own five-second countdown. Settling would outlive it.
    await tester.pump(const Duration(milliseconds: 300));

    expect(commands.offerDrawCalls, 0);

    await tester.tap(find.byKey(E2eKeys.gameOfferDrawConfirm));

    expect(commands.offerDrawCalls, 1);
  });

  testWidgets('no draw while one is already on the table', (tester) async {
    final commands = await _pump(tester, _game(status: .drawOffered));

    await _openMenu(tester);
    await tester.tap(find.byKey(E2eKeys.gameOfferDraw), warnIfMissed: false);
    await tester.pumpAndSettle();

    expect(commands.offerDrawCalls, 0);
  });

  testWidgets('the menu gives fifteen seconds on a board with a clock', (
    tester,
  ) async {
    final commands = await _pump(tester, _game());

    await _openMenu(tester);
    await tester.tap(find.text(_t.controls.addTimeOffer));
    await tester.pumpAndSettle();

    expect(commands.addTimeCalls, 1);
  });

  testWidgets('an unlimited board has no fifteen seconds to give', (
    tester,
  ) async {
    await _pump(tester, _game(timeLimit: .unlimited));
    await _openMenu(tester);

    expect(find.text(_t.controls.addTimeOffer), findsNothing);
  });

  testWidgets('a move-back is asked after a confirmation', (tester) async {
    final commands = await _pump(tester, _game());

    await _openMenu(tester);
    await tester.tap(find.byKey(E2eKeys.gameTakeback));
    // Not settled: the confirmation withdraws itself after five seconds,
    // which settling would run to the end.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byKey(E2eKeys.gameTakebackConfirm));

    expect(commands.offerRevertMoveCalls, 1);
  });

  testWidgets('the narrowest phone fits the button and the menu', (
    tester,
  ) async {
    await _pump(tester, _game());

    expect(tester.takeException(), isNull);
  });
}
