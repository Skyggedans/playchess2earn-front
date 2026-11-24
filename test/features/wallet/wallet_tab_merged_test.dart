import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/user/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/analysis_credits_provider.dart';
import 'package:playchess2earn/src/features/wallet/application/bonus_provider.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/bonus.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/widgets.dart';

/// The one Wallet tab the Balance and Wallet tabs were merged into (EG-813):
/// the balance card with both money actions, the winnings / losses / refunds /
/// referral figures, the AI analysis credits, the ledger with its filters and
/// export, and the on-chain deposits and withdrawals — nothing either tab had
/// left behind.
const _networks = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 12,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: 'https://etherscan.io/tx/{tx}',
  ),
];

const _deposit = WalletDeposit(
  network: .eth,
  token: .usdt,
  amount: 50,
  amountUsd: 50,
  status: .credited,
  txHash: '0xc91a03fe',
  confirmations: 12,
);

const _referral = ReferralSummary(
  code: 'ANNA',
  link: 'https://example.test/join/ANNA',
  referrerReward: 5,
  friendBonus: 5,
  invitedCount: 4,
  joinedCount: 3,
  activeCount: 2,
  available: 12.5,
  clearing: 5,
  earnedTotal: 17.5,
  leaderboardPrivacy: .opted,
);

const _bonus = BonusBalance(
  heldUsd: 25,
  grants: [
    BonusGrant(
      id: 7,
      amountUsd: 25,
      wageringRequiredUsd: 125,
      wageredUsd: 12.5,
      status: .active,
      source: 'PromotionPrize',
    ),
  ],
);

Future<void> _pump(
  WidgetTester tester, {
  required double width,
  BonusBalance? bonus,
}) async {
  final size = Size(width, 5000);

  await tester.binding.setSurfaceSize(size);
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final now = DateTime.now();

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        walletBalanceProvider.overrideWith(
          (ref) async => const WalletBalance(
            availableUsd: 86.5,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
        walletTransactionsProvider.overrideWith(
          (ref) async => [
            WalletTransaction(
              type: .gameWin,
              amount: 12,
              balanceAfter: 86.5,
              createdAt: now.subtract(const Duration(days: 1)),
            ),
            WalletTransaction(
              type: .cryptoDeposit,
              amount: 50,
              balanceAfter: 74.5,
              createdAt: now.subtract(const Duration(days: 2)),
            ),
          ],
        ),
        referralSummaryProvider.overrideWith((ref) async => _referral),
        analysisCreditsProvider.overrideWith(
          (ref) async => const AnalysisCredits(
            balance: 3,
            questionsPerCredit: 10,
            packs: [],
          ),
        ),
        walletNetworksProvider.overrideWith((ref) async => _networks),
        walletDepositsProvider.overrideWith((ref) async => [_deposit]),
        walletWithdrawalsProvider.overrideWith((ref) async => []),
        walletWithdrawalLimitsProvider.overrideWith((ref) async => null),
        bonusBalanceProvider.overrideWith((ref) async => bonus),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: WalletTab(userId: 7)),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

double _top(WidgetTester tester, Finder finder) =>
    tester.getTopLeft(finder.first).dy;

void main() {
  for (final width in [1440.0, 390.0]) {
    testWidgets('at $width one tab holds every section of both old tabs', (
      tester,
    ) async {
      await _pump(tester, width: width);

      // The balance card, with both money actions once.
      expect(find.text('YOUR BALANCE'), findsOneWidget);
      expect(find.text('Add funds'), findsOneWidget);
      expect(find.text('Withdraw funds'), findsOneWidget);

      // The four figures.
      for (final label in [
        'YOUR WINNINGS',
        'YOUR LOSSES',
        'REFUNDED TO YOU',
        'REFERRAL BALANCE',
      ]) {
        expect(find.text(label), findsOneWidget, reason: label);
      }

      // The AI analysis credits.
      expect(find.byKey(E2eKeys.analysisCredits), findsOneWidget);

      // The ledger, its four filters and its export.
      expect(find.text('Transactions'), findsOneWidget);
      expect(find.text('All'), findsWidgets);
      expect(find.text('Games'), findsOneWidget);
      expect(find.text('Bonuses'), findsOneWidget);

      // The on-chain history, told apart from the ledger's filter of the same
      // name, with its own export.
      expect(find.text('Crypto deposits & withdrawals'), findsOneWidget);
      expect(find.text('Deposits & withdrawals'), findsOneWidget);
      expect(find.text('Export CSV'), findsNWidgets(2));

      // Neither tab points at the other any more.
      expect(find.textContaining('Balance tab'), findsNothing);

      expect(tester.takeException(), isNull);
    });

    testWidgets('at $width the sections read top to bottom in order', (
      tester,
    ) async {
      await _pump(tester, width: width);

      final tops = [
        _top(tester, find.text('YOUR BALANCE')),
        _top(tester, find.text('YOUR WINNINGS')),
        _top(tester, find.byKey(E2eKeys.analysisCredits)),
        _top(tester, find.text('Transactions')),
        _top(tester, find.text('Crypto deposits & withdrawals')),
      ];

      for (final (index, top) in tops.indexed.skip(1)) {
        expect(top, greaterThan(tops[index - 1]), reason: 'section $index');
      }
    });

    testWidgets('at $width nothing overflows or leaves the screen', (
      tester,
    ) async {
      await _pump(tester, width: width);

      expect(tester.takeException(), isNull);

      for (final finder in [
        find.text('YOUR BALANCE'),
        find.text('REFERRAL BALANCE'),
        find.byKey(E2eKeys.analysisCredits),
        find.text('Export CSV'),
      ]) {
        for (final element in finder.evaluate()) {
          final rect = tester.getRect(
            find.byElementPredicate((e) => e == element),
          );

          expect(rect.width, greaterThan(0));
          expect(rect.left, greaterThanOrEqualTo(0));
          expect(rect.right, lessThanOrEqualTo(width));
        }
      }
    });
  }

  // EG-815: a promotion's cash prize is held, not available — the card says
  // so beside the balance, and the grant has a card of its own.
  for (final width in [1440.0, 390.0]) {
    testWidgets('at $width a held bonus is named in the balance card', (
      tester,
    ) async {
      await _pump(tester, width: width, bonus: _bonus);

      final t = AppLocale.en.buildSync().wallet.bonuses;

      expect(find.text(t.heldInCard(amount: r'$25.00')), findsOneWidget);
      expect(find.byKey(E2eKeys.walletBonuses), findsOneWidget);
      expect(
        _top(tester, find.byKey(E2eKeys.walletBonuses)),
        greaterThan(_top(tester, find.text('YOUR WINNINGS'))),
      );
      expect(tester.takeException(), isNull);
    });
  }

  testWidgets('no bonus held leaves the balance card as it was', (
    tester,
  ) async {
    await _pump(tester, width: 1440);

    final t = AppLocale.en.buildSync().wallet.bonuses;

    expect(find.text(t.heldInCard(amount: r'$25.00')), findsNothing);
    expect(find.byKey(E2eKeys.walletBonuses), findsNothing);
  });

  testWidgets('a signed-out visitor of /@me is asked to sign in', (
    tester,
  ) async {
    await tester.pumpWidget(
      TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: ProviderScope(child: WalletTab(userId: null)),
          ),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('Sign in to see your wallet'), findsOneWidget);
    expect(find.text('YOUR BALANCE'), findsNothing);
  });
}
