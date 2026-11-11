// The test named `GR-…:` here pins a rule of docs/game-rules.md — the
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
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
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

GameState _game({required String bet}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  status: .inProgress,
  ownSide: .white,
  isSpectator: false,
  fullMoves: 4,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  whitePlayerTime: const Duration(seconds: 300),
  blackPlayerTime: const Duration(seconds: 200),
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: Money.parse(bet, isoCode: 'USDT'),
  ),
);

Future<_RecordingCommands> _pump(
  WidgetTester tester,
  GameState state, {
  required GameControlsStyle style,
}) async {
  final commands = _RecordingCommands();

  tester.view.physicalSize = const Size(480, 800);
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
          home: Scaffold(
            body: GameControls(gameId: _gameId, style: style),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();

  return commands;
}

/// A staked game has no takeback and no gift of time (EG-731): either changes
/// what the two players put their money on, and each is a lever to lean on an
/// opponent with. The server refuses both; the client does not offer them.
void main() {
  testWidgets(
    'GR-INTER-22: a staked game offers no takeback and no gift of time',
    (tester) async {
      await _pump(tester, _game(bet: '10'), style: .menu);

      await tester.tap(find.byKey(E2eKeys.gameMoreMenu));
      await tester.pumpAndSettle();

      // The draw stays: it ends a game, it does not change one.
      expect(find.byKey(E2eKeys.gameOfferDraw), findsOneWidget);
      expect(find.byKey(E2eKeys.gameTakeback), findsNothing);
      expect(find.text(_t.controls.addTimeOffer), findsNothing);
    },
  );

  testWidgets('nor does the row of icons under the move list', (tester) async {
    await _pump(tester, _game(bet: '10'), style: .icons);

    expect(find.byKey(E2eKeys.gameOfferDraw), findsOneWidget);
    expect(find.byKey(E2eKeys.gameTakeback), findsNothing);
    expect(find.text(_t.controls.addTime), findsNothing);
  });

  testWidgets('a free game offers both', (tester) async {
    await _pump(tester, _game(bet: '0'), style: .menu);

    await tester.tap(find.byKey(E2eKeys.gameMoreMenu));
    await tester.pumpAndSettle();

    expect(find.byKey(E2eKeys.gameTakeback), findsOneWidget);
    expect(find.text(_t.controls.addTimeOffer), findsOneWidget);
  });
}
