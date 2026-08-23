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
import 'package:playchess2earn/src/features/running_games/domain/enums/live_card_density.dart';
import 'package:playchess2earn/src/features/running_games/presentation/widgets/live_game_card.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/user/integration/widgets.dart';

const _gameId = 'g1';

final _snapshot = GameState(
  id: _gameId,
  receivedAt: DateTime(2026, 8, 23),
  fen: 'rnbqkbnr/pppppppp/8/8/8/8/PPPPPPPP/RNBQKBNR w KQkq - 0 1',
  whitePlayerNickname: 'angryswan732',
  blackPlayerNickname: 'kingslayer_x',
  whitePlayerTime: const Duration(minutes: 6, seconds: 5),
  blackPlayerTime: const Duration(minutes: 7, seconds: 42),
  currentSide: .white,
  lobbyGame: Game.defaults().copyWith(
    timeLimit: .limited,
    bet: Money.fromNum(100, isoCode: 'USDT'),
    whitePlayer: const User(id: 1, nickname: 'angryswan732', reputation: 91),
    blackPlayer: const User(id: 2, nickname: 'kingslayer_x', reputation: 88),
  ),
);

Future<void> _pump(WidgetTester tester, LiveCardDensity density) async {
  tester.view.physicalSize = const Size(420, 1200);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        liveGameStateProvider(
          _gameId,
        ).overrideWith((ref) => Stream.value(_snapshot)),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SizedBox(
              width: 320,
              child: LiveGameCard(snapshot: _snapshot, density: density),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the feed card spells the prize out', (tester) async {
    await _pump(tester, .feed);

    expect(find.text('Win '), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(find.text(' pool'), findsNothing);
    expect(find.byType(ReputationPill), findsNWidgets(2));
  });

  testWidgets('the grid card says the same thing shorter', (tester) async {
    await _pump(tester, .grid);

    expect(find.text(' pool'), findsOneWidget);
    expect(find.text('200'), findsOneWidget);
    expect(find.text('Win '), findsNothing);
    // No room for the trust pill next to a rating at 300 px.
    expect(find.byType(ReputationPill), findsNothing);
  });

  testWidgets('both densities keep the board, the players and the way in', (
    tester,
  ) async {
    for (final density in LiveCardDensity.values) {
      await _pump(tester, density);

      expect(find.text('angryswan732'), findsOneWidget);
      expect(find.text('kingslayer_x'), findsOneWidget);
      expect(find.text('Watch'), findsOneWidget);
      expect(find.text('6:05'), findsOneWidget);
    }
  });
}
