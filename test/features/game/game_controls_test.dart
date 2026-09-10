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
  lobbyGame: Game.defaults().copyWith(
    timeLimit: timeLimit,
    bet: Money.parse('10', isoCode: 'USDT'),
  ),
);

Future<void> _pump(WidgetTester tester, GameState gameState) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        gameStateFeedProvider(
          _gameId,
        ).overrideWith(() => _StubGameStateFeed(gameState)),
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

    final button = tester.widget<TextButton>(
      find.ancestor(
        of: find.text(_l10n.addTime),
        matching: find.byType(TextButton),
      ),
    );

    expect(button.onPressed, isNull);
  });
}
