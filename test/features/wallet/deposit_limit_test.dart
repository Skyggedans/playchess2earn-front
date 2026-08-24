import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/responsible/application/responsible_provider.dart';
import 'package:playchess2earn/src/features/responsible/domain/entities/responsible_state.dart';
import 'package:playchess2earn/src/features/responsible/integration/widgets.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';
import 'package:playchess2earn/src/features/wallet/integration/dialogs.dart';

const _ethOnly = [
  WalletNetworkInfo(
    network: .eth,
    supportedTokens: [.usdt, .usdc],
    confirmationsRequired: 12,
    withdrawalFeeUsd: 1,
    minWithdrawalUsd: 5,
    dailyWithdrawalLimitUsd: 1000,
    explorerTxUrl: '',
  ),
];

WalletDepositAddress _address({WalletDepositLimit? limit}) =>
    WalletDepositAddress(
      network: .eth,
      address: '0x00000000000000000000000000000000000000ee',
      supportedTokens: const [.usdt, .usdc],
      confirmationsRequired: 12,
      minDepositUsd: 10,
      responsible: limit,
    );

WalletDepositLimit _limit({
  double cap = 500,
  double used = 450,
  String period = 'DAY',
}) => WalletDepositLimit(
  period: period,
  capUsd: cap,
  usedUsd: used,
  remainingUsd: (cap - used).clamp(0, cap),
  resetsAt: DateTime.now().add(const Duration(hours: 5, minutes: 58)),
  setAt: DateTime(2026, 6, 2),
);

Future<void> _pump(
  WidgetTester tester, {
  WalletDepositLimit? limit,
  ResponsibleBreak? activeBreak,
}) async {
  await tester.binding.setSurfaceSize(const Size(1000, 2000));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        walletNetworksProvider.overrideWith((ref) async => _ethOnly),
        walletDepositAddressProvider(
          WalletNetwork.eth,
        ).overrideWith((ref) async => _address(limit: limit)),
        walletActiveDepositIntentsProvider.overrideWith(
          (ref) async => const [],
        ),
        responsibleProvider.overrideWith(
          () => _StubResponsible(ResponsibleState(activeBreak: activeBreak)),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(body: WalletDepositDialog()),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

/// Answers the deposit step's break lookup without a repository. The break is
/// the whole variable here — the limits are covered by the cap tests above.
class _StubResponsible extends ResponsibleNotifier {
  _StubResponsible(this._state);

  final ResponsibleState _state;

  @override
  Future<ResponsibleState> build() async => _state;
}

Finder get _amountField => find.byType(TextField);

/// The kit dims a disabled button and drops its tap handler; the opacity is
/// what a test can see.
double _continueOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(of: find.text('Continue'), matching: find.byType(Opacity))
          .first,
    )
    .opacity;

void main() {
  testWidgets('no cap set means no bar and nothing in the way', (tester) async {
    await _pump(tester);

    expect(find.byType(RgDepositUsage), findsNothing);
    expect(find.byType(RgDepositReachedPanel), findsNothing);
    expect(_continueOpacity(tester), 1);
  });

  testWidgets('a cap draws how much room is left in the window', (
    tester,
  ) async {
    await _pump(tester, limit: _limit());

    expect(find.byType(RgDepositUsage), findsOneWidget);
    expect(
      find.text(r'Today: $450 of $500 deposited — $50 of room left'),
      findsOneWidget,
    );
  });

  testWidgets('the sentence follows whichever window actually binds', (
    tester,
  ) async {
    await _pump(tester, limit: _limit(cap: 1500, used: 1400, period: 'WEEK'));

    expect(find.textContaining('This week:'), findsOneWidget);
    expect(find.textContaining('Today:'), findsNothing);
  });

  testWidgets('an amount past the room left blocks Continue and offers the '
      'remainder', (tester) async {
    await _pump(tester, limit: _limit());

    await tester.enterText(_amountField, '150');
    await tester.pumpAndSettle();

    expect(find.byType(RgDepositOverBanner), findsOneWidget);
    expect(find.text(r'Make it $50'), findsOneWidget);
    expect(_continueOpacity(tester), lessThan(1));
  });

  testWidgets('taking the offer fills in exactly what is left', (tester) async {
    await _pump(tester, limit: _limit());

    await tester.enterText(_amountField, '150');
    await tester.pumpAndSettle();
    await tester.tap(find.text(r'Make it $50'));
    await tester.pumpAndSettle();

    expect(find.byType(RgDepositOverBanner), findsNothing);
    expect(_continueOpacity(tester), 1);
  });

  testWidgets('an amount inside the room left is left alone', (tester) async {
    await _pump(tester, limit: _limit());

    await tester.enterText(_amountField, '40');
    await tester.pumpAndSettle();

    expect(find.byType(RgDepositOverBanner), findsNothing);
    expect(_continueOpacity(tester), 1);
  });

  testWidgets('a reached cap dims the amount field rather than hiding it', (
    tester,
  ) async {
    await _pump(tester, limit: _limit(used: 500));

    expect(find.byType(RgDepositReachedPanel), findsOneWidget);
    expect(_continueOpacity(tester), lessThan(1));

    // Dimmed and inert, but still on screen: an empty space says nothing about
    // why nothing happens.
    final ignoring = tester.widget<IgnorePointer>(
      find
          .ancestor(of: _amountField, matching: find.byType(IgnorePointer))
          .first,
    );

    expect(ignoring.ignoring, isTrue);
  });

  testWidgets('a reached cap says when the window resets', (tester) async {
    await _pump(tester, limit: _limit(used: 500));

    expect(find.textContaining('resets in'), findsOneWidget);
    expect(find.textContaining(r'$500 of $500 deposited'), findsOneWidget);
  });

  // `ResponsibleEnforcementService.depositRefusal` checks the break before any
  // cap, so the server 423s this deposit whatever the form does. Saying so up
  // front is the difference between a refusal and a mystery.
  testWidgets('a break closes the form outright, cap or no cap', (
    tester,
  ) async {
    await _pump(
      tester,
      activeBreak: ResponsibleBreak(
        kind: .timeout,
        startedAt: DateTime.now(),
        endsAt: DateTime.now().add(const Duration(days: 3)),
      ),
    );

    expect(find.byType(RgBreakTakeover), findsOneWidget);
    expect(_amountField, findsNothing);
  });

  testWidgets('no break leaves the deposit form alone', (tester) async {
    await _pump(tester);

    expect(find.byType(RgBreakTakeover), findsNothing);
    expect(_amountField, findsOneWidget);
  });
}
