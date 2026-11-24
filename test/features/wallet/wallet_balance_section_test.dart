import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/utils/providers/file_saver.dart';
import 'package:playchess2earn/src/features/user/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/analysis_credits_provider.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/wallet_balance_section.dart';

const _balance = WalletBalance(
  availableUsd: 86.5,
  pendingUsd: 0,
  currency: 'USD',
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

typedef _Saved = ({String filename, String text, String mimeType});

Future<void> _pump(
  WidgetTester tester,
  List<WalletTransaction> transactions, {
  bool isHistoryFailing = false,
  bool isReferralFailing = false,
  List<_Saved>? saved,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        walletBalanceProvider.overrideWith((ref) async => _balance),
        analysisCreditsProvider.overrideWith(
          (ref) async => const AnalysisCredits(
            balance: 1,
            questionsPerCredit: 10,
            packs: [],
          ),
        ),
        walletTransactionsProvider.overrideWith(
          (ref) async =>
              isHistoryFailing ? throw Exception('offline') : transactions,
        ),
        referralSummaryProvider.overrideWith(
          (ref) async =>
              isReferralFailing ? throw Exception('offline') : _referral,
        ),
        fileSaverProvider.overrideWithValue(({
          required String filename,
          required String text,
          required String mimeType,
        }) async {
          saved?.add((filename: filename, text: text, mimeType: mimeType));
        }),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: WalletBalanceSection()),
          ),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  /// The decision screen tells an accused who won their appeal that the money
  /// is back; the ledger is where they check, so it must say the same.
  testWidgets('a clawback returned on appeal is named in the ledger', (
    tester,
  ) async {
    await _pump(tester, [
      WalletTransaction(
        type: .fairPlayClawbackReturn,
        amount: 17,
        balanceAfter: 86.5,
        createdAt: DateTime(2026, 6, 16, 9, 12),
      ),
    ]);

    expect(find.text('Fair play — returned on appeal'), findsOneWidget);
    expect(find.text('Other'), findsNothing);
  });

  /// A moderator is paid for reviewing cases (EG-667), and the wallet is where
  /// they check the figure their profile card quotes. Filed under "Other" it
  /// reads as money from nowhere.
  testWidgets('a Tribunal review fee is named in the ledger', (tester) async {
    await _pump(tester, [
      WalletTransaction(
        type: .moderatorFee,
        amount: 0.4,
        balanceAfter: 86.9,
        referenceType: 'TribunalCase',
        referenceId: '1531',
        createdAt: DateTime(2026, 6, 16, 9, 12),
      ),
    ]);

    expect(find.text('Tribunal review fee'), findsOneWidget);
    expect(find.text('Other'), findsNothing);
  });

  /// EG-712: a failed load used to draw an empty ledger and $0 totals, which
  /// tells a player whose deposit went through that it never did.
  testWidgets('a history that fails to load says so, not that it is empty', (
    tester,
  ) async {
    await _pump(tester, const [], isHistoryFailing: true);

    expect(
      find.text("Couldn't load your transactions. Try again."),
      findsOneWidget,
    );
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('No transactions yet'), findsNothing);
    expect(find.text('Your winnings'), findsNothing);
  });

  /// The mockup's fourth cell is the referral balance, read from the same
  /// summary the Referrals tab shows (EG-774).
  testWidgets('the breakdown names the referral balance, not deposits', (
    tester,
  ) async {
    await _pump(tester, const []);

    expect(find.text('REFERRAL BALANCE'), findsOneWidget);
    expect(find.text(r'$12.50'), findsOneWidget);
    expect(find.text('DEPOSITED'), findsNothing);
  });

  testWidgets('a referral balance that cannot be read is a dash, not zero', (
    tester,
  ) async {
    await _pump(tester, const [], isReferralFailing: true);

    expect(find.text('REFERRAL BALANCE'), findsOneWidget);
    expect(find.text('—'), findsOneWidget);
    expect(find.text(r'$0.00'), findsNothing);
  });

  /// The chart's title promises 30 days, so the curve and the net over it are
  /// the last 30 days: from the balance the window opened on to the latest.
  testWidgets('the 30-day chart states the net change over its own series', (
    tester,
  ) async {
    final now = DateTime.now();

    await _pump(tester, [
      WalletTransaction(
        type: .gameWin,
        amount: 5.25,
        balanceAfter: 65.25,
        createdAt: now.subtract(const Duration(days: 2)),
      ),
      WalletTransaction(
        type: .gameWin,
        amount: 10,
        balanceAfter: 60,
        createdAt: now.subtract(const Duration(days: 10)),
      ),
      WalletTransaction(
        type: .cryptoDeposit,
        amount: 50,
        balanceAfter: 50,
        createdAt: now.subtract(const Duration(days: 40)),
      ),
    ]);

    expect(find.text('Balance — last 30 days'), findsOneWidget);
    expect(find.text(r'net +$15.25'), findsOneWidget);
  });

  testWidgets('a fall over the 30 days is a negative net', (tester) async {
    final now = DateTime.now();

    await _pump(tester, [
      WalletTransaction(
        type: .gameLoss,
        amount: -7.5,
        balanceAfter: 42.5,
        createdAt: now.subtract(const Duration(days: 1)),
      ),
      WalletTransaction(
        type: .cryptoDeposit,
        amount: 50,
        balanceAfter: 50,
        createdAt: now.subtract(const Duration(days: 3)),
      ),
    ]);

    expect(find.text('net −\$7.50'), findsOneWidget);
  });

  testWidgets('Export CSV saves every transaction the card shows, escaped', (
    tester,
  ) async {
    final saved = <_Saved>[];

    await _pump(tester, [
      WalletTransaction(
        type: .moderatorFee,
        amount: 0.4,
        balanceAfter: 86.9,
        referenceType: 'TribunalCase',
        referenceId: '15,31',
        createdAt: DateTime.utc(2026, 6, 16, 9, 12),
      ),
      WalletTransaction(
        type: .gameLoss,
        amount: -5,
        balanceAfter: 86.5,
        referenceType: 'Game',
        referenceId: 'ab"c',
        createdAt: DateTime.utc(2026, 6, 15, 20),
      ),
    ], saved: saved);

    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();

    expect(saved, hasLength(1));
    expect(saved.single.filename, 'balance-transactions.csv');
    expect(saved.single.mimeType, 'text/csv');
    expect(saved.single.text.trimRight().split('\r\n'), [
      'Date,Type,Amount (USD),Balance after (USD),Reference',
      '2026-06-16T09:12:00.000Z,Tribunal review fee,0.40,86.90,'
          '"TribunalCase 15,31"',
      '2026-06-15T20:00:00.000Z,Game loss,-5.00,86.50,"Game ab""c"',
    ]);
  });

  testWidgets('Export CSV follows the filter', (tester) async {
    final saved = <_Saved>[];

    await _pump(tester, [
      WalletTransaction(
        type: .cryptoDeposit,
        amount: 50,
        balanceAfter: 136.5,
        createdAt: DateTime.utc(2026, 6, 17),
      ),
      WalletTransaction(
        type: .gameLoss,
        amount: -5,
        balanceAfter: 86.5,
        createdAt: DateTime.utc(2026, 6, 15, 20),
      ),
    ], saved: saved);

    await tester.tap(find.text('Games'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Export CSV'));
    await tester.pumpAndSettle();

    expect(saved.single.text, contains('Game loss'));
    expect(saved.single.text, isNot(contains('136.50')));
  });
}
