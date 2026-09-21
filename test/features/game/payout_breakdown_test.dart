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
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/domain/enums/enums.dart';
import 'package:playchess2earn/src/features/game/presentation/widgets/payout_breakdown.dart';
import 'package:playchess2earn/src/features/wallet/integration/providers.dart';

final _l10n = AppLocale.en.buildSync().game.payout;

Money _usdt(String amount) => Money.parse(amount, isoCode: 'USDT');

GameState _settled({
  required GameSide? winner,
  GameStatus? status,
  String stake = '10',
  String rake = '0.50',
  bool isSettled = true,
  int? rakeBps,
}) => GameState(
  id: 'g1',
  receivedAt: DateTime.now(),
  ownSide: .white,
  winnerSide: winner,
  whitePlayerNickname: 'you',
  blackPlayerNickname: 'qwerty56',
  status: status ?? (winner == null ? .drawn : .forfeited),
  isSpectator: false,
  stakeAmount: _usdt(stake),
  rakeAmount: _usdt(rake),
  isSettled: isSettled,
  settlementRakeBps: rakeBps,
  lobbyGame: Game.defaults().copyWith(bet: _usdt(stake)),
);

Future<void> _pump(
  WidgetTester tester,
  GameState gameState, {
  WalletBalance? balance,
}) async {
  tester.view.physicalSize = const Size(900, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.resetPhysicalSize);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) => Future.value(
            balance ??
                const WalletBalance(
                  availableUsd: 115.5,
                  pendingUsd: 0,
                  currency: 'USD',
                ),
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: PayoutBreakdown(gameState: gameState),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('a loss shows the pot, the rake and what the winner takes', (
    tester,
  ) async {
    await _pump(tester, _settled(winner: .black));

    expect(find.text(_l10n.yourStake), findsOneWidget);
    expect(find.text(_l10n.pot), findsOneWidget);
    expect(find.text(_l10n.rake), findsOneWidget);
    expect(
      find.text(_l10n.paidToOpponent(opponent: 'qwerty56')),
      findsOneWidget,
    );
    // Stake 10 twice, a 20 pot, 0.50 rake and 9.50 to the winner.
    expect(find.text('10'), findsNWidgets(2));
    expect(find.text('20'), findsOneWidget);
    expect(find.text('0.50'), findsOneWidget);
    expect(find.text('9.50'), findsOneWidget);
  });

  testWidgets('a win credits the same maths to this player', (tester) async {
    await _pump(tester, _settled(winner: .white));

    expect(find.text(_l10n.creditedToBalance), findsOneWidget);
    expect(find.text('9.50'), findsOneWidget);
  });

  testWidgets('each side of a forfeit is told the rule runs both ways', (
    tester,
  ) async {
    await _pump(tester, _settled(winner: .white));

    expect(find.text(_l10n.symmetryWin(opponent: 'qwerty56')), findsOneWidget);

    await _pump(tester, _settled(winner: .black));

    expect(find.text(_l10n.symmetry), findsOneWidget);
  });

  testWidgets('a draw refunds the stake and takes no rake', (tester) async {
    await _pump(tester, _settled(winner: null, rake: '0'));

    expect(find.text(_l10n.refunded), findsOneWidget);
    expect(find.text(_l10n.rake), findsNothing);
  });

  testWidgets('GR-SCORE-06: an aborted game still says where the stake went', (
    tester,
  ) async {
    // The result modal used to drop the breakdown on an abort, so the player
    // read "game aborted" and nothing at all about their money.
    await _pump(tester, _settled(winner: null, status: .aborted, rake: '0'));

    expect(find.text(_l10n.refunded), findsOneWidget);
    expect(find.text(_l10n.rake), findsNothing);
    // Both stakes and the refund total: the 10 that went in comes back whole.
    expect(find.text('10'), findsNWidgets(3));
    expect(find.text('20'), findsOneWidget);
  });

  testWidgets('the balance line is real, and only shown once money moved', (
    tester,
  ) async {
    await _pump(tester, _settled(winner: .black));

    expect(find.text(_l10n.balanceNow(balance: '115.50')), findsOneWidget);
    expect(find.text(_l10n.notSettled), findsNothing);
  });

  testWidgets(
    'with settlement off, the maths shows but no balance is claimed',
    (tester) async {
      await _pump(tester, _settled(winner: .black, isSettled: false));

      expect(find.text(_l10n.notSettled), findsOneWidget);
      expect(find.text(_l10n.balanceNow(balance: '115.50')), findsNothing);
      expect(find.text('9.50'), findsOneWidget);
    },
  );

  testWidgets('a casual game has no breakdown to show', (tester) async {
    await _pump(
      tester,
      _settled(winner: .black).copyWith(stakeAmount: null, rakeAmount: null),
    );

    expect(find.text(_l10n.yourStake), findsNothing);
  });

  testWidgets('the rake row names the rate the server charges', (tester) async {
    await _pump(tester, _settled(winner: .white, rakeBps: 500));

    // From the frame, not the copy: the mockup says 10% and the server takes 5%.
    expect(find.text(_l10n.rakePercent(percent: '5')), findsOneWidget);
    expect(find.text(_l10n.rake), findsNothing);
  });

  testWidgets('a fraction of a percent survives the trip', (tester) async {
    await _pump(tester, _settled(winner: .white, rakeBps: 250));

    expect(find.text(_l10n.rakePercent(percent: '2.5')), findsOneWidget);
  });

  testWidgets('a frame that names no rate keeps the bare label', (
    tester,
  ) async {
    await _pump(tester, _settled(winner: .white));

    expect(find.text(_l10n.rake), findsOneWidget);
  });
}
