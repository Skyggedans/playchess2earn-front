import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/running_games/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/presentation/widgets/live_game_card.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

const _white = User(
  id: 1,
  email: 'white@example.com',
  nickname: 'whiteplayer',
  rating: 1500,
  reputation: 91,
);

const _black = User(
  id: 2,
  email: 'black@example.com',
  nickname: 'blackplayer',
  rating: 1480,
  reputation: 44,
);

Game _lobby({User? white, User? black}) => Game(
  id: 'g1',
  bet: Money.fromNum(10, isoCode: 'USDT'),
  type: .public,
  side: .random,
  time: const Duration(minutes: 3),
  timeIncrement: const Duration(seconds: 2),
  timeLimit: .limited,
  variant: .classic,
  rating: .rated,
  recordable: false,
  whitePlayer: white,
  blackPlayer: black,
);

GameState _snapshot({User? white, User? black}) => GameState(
  receivedAt: DateTime(2026),
  id: 'g1',
  status: .inProgress,
  ownSide: .white,
  currentSide: .white,
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  whitePlayerNickname: 'whiteplayer',
  blackPlayerNickname: 'blackplayer',
  lobbyGame: _lobby(white: white, black: black),
);

Future<void> _pump(WidgetTester tester, GameState snapshot) async {
  tester.view.physicalSize = const Size(500, 1000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        liveGameStateProvider(
          'g1',
        ).overrideWith((ref) => Stream.value(snapshot)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: LiveGameCard(snapshot: snapshot),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets("a live card shows both players' trust scores", (tester) async {
    await _pump(tester, _snapshot(white: _white, black: _black));

    // Both lobby layouts carry this; the live cards used to show no trust
    // signal at all, on boards with money on them.
    expect(find.text('91'), findsOneWidget);
    expect(find.text('44'), findsOneWidget);
  });

  testWidgets('a frame without a score shows nothing rather than a dash', (
    tester,
  ) async {
    await _pump(tester, _snapshot());

    // With no player payload there is no score to render; the row must not
    // fall back to the pill's unknown state and imply one was expected.
    expect(find.text('—'), findsNothing);
  });
}
