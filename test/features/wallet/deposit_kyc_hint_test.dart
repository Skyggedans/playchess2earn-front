import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/kyc/integration/providers.dart';
import 'package:playchess2earn/src/features/wallet/application/network_mode_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/presentation/steps/deposit_pay_step.dart';

const _line = 'Withdrawals require a one-time ID check.';

WalletDepositIntent _intent() => WalletDepositIntent(
  id: 7,
  network: .eth,
  token: .usdt,
  address: '0x71C7656EC7ab88b098defB751B7401B5f6d8976F',
  expectedAmountUsd: 50,
  receivedAmountUsd: 0,
  state: .awaiting,
  isRejected: false,
  confirmations: 0,
  confirmationsRequired: 12,
  minDepositUsd: 10,
  explorerTxUrl: '',
  expiresAt: DateTime.now().add(const Duration(minutes: 29)),
  deposits: const [],
  unmatchedDeposits: const [],
  balanceUsd: 0,
);

KycStanding _standing(KycStatus status) => KycStanding(
  status: status,
  isVerified: status == .approved,
  reviewEtaHours: 24,
  canSubmit: false,
  maxDocumentBytes: 4194304,
);

Future<void> _pump(WidgetTester tester, KycStatus status) async {
  await tester.binding.setSurfaceSize(const Size(800, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 440,
              child: DepositPayStep(intent: _intent()),
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/settings/verification',
        builder: (_, _) => const Scaffold(body: Text('identity check page')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [
        kycStandingProvider.overrideWith((ref) async => _standing(status)),
        // The pay step names test chains on the test site (EG-852); here the
        // real site's, with no request to the server.
        walletNetworkModeProvider.overrideWith((ref) async => .off),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pump();
  await tester.pump();
}

/// The deposit step says, before the money goes in, that taking it out needs
/// a one-time ID check — and offers the check while it is not passed (EG-845).
void main() {
  for (final status in [
    KycStatus.notStarted,
    KycStatus.draft,
    KycStatus.inReview,
    KycStatus.rejected,
  ]) {
    testWidgets('an account ${status.name} is told withdrawals need the check, '
        'with a way to it', (tester) async {
      await _pump(tester, status);

      expect(find.text(_line), findsOneWidget);
      expect(tester.getSize(find.text(_line)).height, greaterThan(0));

      final link = find.byKey(E2eKeys.depositKycVerify);

      expect(link, findsOneWidget);
      expect(
        find.descendant(of: link, matching: find.text('Verify now')),
        findsOneWidget,
      );
      expect(tester.getSize(link).height, greaterThan(0));
    });
  }

  testWidgets('Verify now opens the identity check', (tester) async {
    await _pump(tester, .notStarted);

    await tester.tap(find.byKey(E2eKeys.depositKycVerify));
    await tester.pump();
    await tester.pump();

    expect(find.text('identity check page'), findsOneWidget);
  });

  testWidgets('an approved account sees no line and no link', (tester) async {
    await _pump(tester, .approved);

    expect(find.text(_line), findsNothing);
    expect(find.byKey(E2eKeys.depositKycVerify), findsNothing);
  });
}
