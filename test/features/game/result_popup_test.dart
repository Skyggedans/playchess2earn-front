import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/payout_breakdown.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/result_popup.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

final _game = AppLocale.en.buildSync().game;
final _payout = _game.payout;

Money _usdt(String amount) => Money.parse(amount, isoCode: 'USDT');

GameState _finished({
  required GameStatus status,
  GameSide? winner,
  bool isSpectator = false,
  String stake = '10',
  String rake = '0.50',
}) => GameState(
  id: 'g1',
  receivedAt: DateTime.now(),
  ownSide: isSpectator ? null : .white,
  winnerSide: winner,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  status: status,
  isSpectator: isSpectator,
  stakeAmount: _usdt(stake),
  rakeAmount: _usdt(rake),
  isSettled: true,
  lobbyGame: Game.defaults().copyWith(bet: _usdt(stake)),
);

Future<void> _pump(WidgetTester tester, GameState gameState) async {
  tester.view.physicalSize = const Size(900, 1600);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) async => const WalletBalance(
            availableUsd: 115.5,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: ResultPopup(
              gameId: 'g1',
              gameState: gameState,
              meIsOfferer: false,
              onDismiss: () {},
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('an aborted game states the refund instead of going silent', (
    tester,
  ) async {
    // The popup used to gate the whole breakdown on `!isAborted`, so a player
    // whose game was aborted read "game aborted" and nothing about their stake.
    await _pump(
      tester,
      _finished(status: .aborted, winner: null, rake: '0'),
    );

    // Headline and the ending line both say it; one of them is enough.
    expect(find.text(_game.gameAborted), findsWidgets);
    expect(find.byType(PayoutBreakdown), findsOneWidget);
    expect(find.text(_payout.refunded), findsOneWidget);
  });

  testWidgets('an aborted game shows no score, because none was played', (
    tester,
  ) async {
    await _pump(
      tester,
      _finished(status: .aborted, winner: null, rake: '0'),
    );

    expect(find.textContaining('–'), findsNothing);
  });

  testWidgets('a spectator is told nothing about anyone\'s money', (
    tester,
  ) async {
    await _pump(
      tester,
      _finished(status: .finished, winner: .white, isSpectator: true),
    );

    expect(find.byType(PayoutBreakdown), findsNothing);
  });

  testWidgets('a decided game still shows the score and what was credited', (
    tester,
  ) async {
    await _pump(tester, _finished(status: .finished, winner: .white));

    expect(find.text(_payout.creditedToBalance), findsOneWidget);
    expect(find.text('9.50'), findsOneWidget);
  });
}
