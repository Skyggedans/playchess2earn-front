import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/wallet/application/analysis_credits_provider.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/analysis_credits.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/domain/repositories/analysis_credits_repository.dart';
import 'package:playchess2earn/src/features/wallet/presentation/widgets/analysis_credits_section.dart';

final _t = AppLocale.en.buildSync().wallet.analysisCredits;

const _packs = [
  AnalysisCreditPack(id: 'credits-10', credits: 10, priceUsd: 1),
  AnalysisCreditPack(id: 'credits-50', credits: 50, priceUsd: 4),
  AnalysisCreditPack(id: 'credits-200', credits: 200, priceUsd: 12),
];

/// Credits the test controls: the balance, and how each purchase is answered.
class _FakeCredits implements AnalysisCreditsRepository {
  int balance = 1;
  int reads = 0;
  final List<({String packId, String key})> purchases = [];

  /// The next answers to a purchase, in turn; a refusal is thrown.
  final List<Object> answers = [];

  @override
  Future<AnalysisCredits> getCredits() async {
    reads += 1;

    return AnalysisCredits(
      balance: balance,
      questionsPerCredit: 10,
      packs: _packs,
    );
  }

  @override
  Future<AnalysisCreditPurchase> purchase({
    required String packId,
    required String idempotencyKey,
  }) async {
    purchases.add((packId: packId, key: idempotencyKey));

    final answer = answers.isEmpty ? null : answers.removeAt(0);

    if (answer is AnalysisCreditPurchaseRefusal) {
      throw AnalysisCreditPurchaseException(answer);
    }

    final pack = _packs.firstWhere((pack) => pack.id == packId);

    balance += pack.credits;

    return AnalysisCreditPurchase(
      balance: balance,
      credits: pack.credits,
      priceUsd: pack.priceUsd,
      availableUsd: 10,
      isReplayed: false,
    );
  }
}

Future<_FakeCredits> _pump(WidgetTester tester) async {
  final credits = _FakeCredits();

  await tester.binding.setSurfaceSize(const Size(900, 900));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        analysisCreditsRepositoryProvider.overrideWithValue(credits),
        walletBalanceProvider.overrideWith(
          (ref) async => const WalletBalance(
            availableUsd: 10,
            pendingUsd: 0,
            currency: 'USD',
          ),
        ),
        walletTransactionsProvider.overrideWith((ref) async => const []),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(child: AnalysisCreditsSection()),
          ),
        ),
      ),
    ),
  );
  await tester.pumpAndSettle();

  return credits;
}

Future<void> _buy(WidgetTester tester, String packId) async {
  await tester.tap(find.byKey(E2eKeys.analysisCreditPackBuy(packId)));
  await tester.pumpAndSettle();
  await tester.tap(find.byKey(E2eKeys.analysisCreditPurchaseConfirm));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('the balance and the three packs are shown with their prices', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('1 credit'), findsOneWidget);
    expect(find.text('10 credits'), findsOneWidget);
    expect(find.text('50 credits'), findsOneWidget);
    expect(find.text('200 credits'), findsOneWidget);
    expect(find.text(r'$1.00'), findsOneWidget);
    expect(find.text(r'$4.00'), findsOneWidget);
    expect(find.text(r'$12.00'), findsOneWidget);
  });

  testWidgets('a pack is bought only once the price is confirmed', (
    tester,
  ) async {
    final credits = await _pump(tester);

    await tester.tap(find.byKey(E2eKeys.analysisCreditPackBuy('credits-50')));
    await tester.pumpAndSettle();

    expect(find.text(_t.confirmTitle(credits: '50 credits')), findsOneWidget);
    expect(find.text(_t.confirmBody(price: r'$4.00')), findsOneWidget);

    await tester.tap(find.text(_t.cancel));
    await tester.pumpAndSettle();

    expect(credits.purchases, isEmpty);

    await _buy(tester, 'credits-50');

    expect(credits.purchases.map((p) => p.packId), ['credits-50']);
    expect(
      find.text(_t.bought(credits: '50 credits', balance: '51 credits')),
      findsOneWidget,
    );
    expect(find.text('51 credits'), findsOneWidget);
  });

  testWidgets('a balance short of the price says so and offers a deposit', (
    tester,
  ) async {
    final credits = await _pump(tester);

    credits.answers.add(AnalysisCreditPurchaseRefusal.insufficientFunds);
    await _buy(tester, 'credits-200');

    expect(find.text(_t.insufficientFunds), findsOneWidget);
    expect(find.text(_t.addFunds), findsOneWidget);
    expect(find.text('1 credit'), findsOneWidget);
  });

  testWidgets('a break says purchases are paused, with no deposit offered', (
    tester,
  ) async {
    final credits = await _pump(tester);

    credits.answers.add(AnalysisCreditPurchaseRefusal.paused);
    await _buy(tester, 'credits-10');

    expect(find.text(_t.paused), findsOneWidget);
    expect(find.text(_t.addFunds), findsNothing);
  });

  testWidgets('a purchase whose answer never came is retried under the same '
      'key, and the next purchase gets a new one', (tester) async {
    final credits = await _pump(tester);

    credits.answers.add(AnalysisCreditPurchaseRefusal.failed);
    await _buy(tester, 'credits-10');

    expect(find.text(_t.failed), findsOneWidget);

    await _buy(tester, 'credits-10');
    await _buy(tester, 'credits-10');

    final keys = credits.purchases.map((p) => p.key).toList();

    expect(keys, hasLength(3));
    expect(keys[1], keys[0]);
    expect(keys[2], isNot(keys[0]));
    expect(
      keys.every((key) => RegExp(r'^[0-9a-f]{32}$').hasMatch(key)),
      isTrue,
    );
  });

  testWidgets('a credits read that failed offers to try again', (tester) async {
    await tester.pumpWidget(
      ProviderScope(
        retry: (_, _) => null,
        overrides: [
          analysisCreditsProvider.overrideWith(
            (ref) async => throw Exception('offline'),
          ),
        ],
        child: TranslationProvider(
          child: MaterialApp(
            theme: darkTheme,
            home: const Scaffold(body: AnalysisCreditsSection()),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text(_t.loadFailed), findsOneWidget);
  });
}
