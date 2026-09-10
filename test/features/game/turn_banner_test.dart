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
}) => GameState(
  id: _gameId,
  receivedAt: DateTime.now(),
  status: status,
  currentSide: currentSide,
  ownSide: ownSide,
  isSpectator: ownSide == null,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
);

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
    await _pump(
      tester,
      _state(status: .inProgress, currentSide: .white),
    );

    expect(find.text(_l10n.yourMove), findsOneWidget);
    expect(find.byType(PulsingDot), findsOneWidget);
  });

  testWidgets('the opponent thinking is named and quiet', (tester) async {
    await _pump(
      tester,
      _state(status: .inProgress, currentSide: .black),
    );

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
}
