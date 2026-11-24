import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/onboarding/application/onboarding_providers.dart';
import 'package:playchess2earn/src/features/onboarding/domain/entities/onboarding.dart';
import 'package:playchess2earn/src/features/onboarding/presentation/steps/step_money.dart';

Future<void> _pump(
  WidgetTester tester,
  Future<OnboardingState> Function() state,
) async {
  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      overrides: [onboardingStateProvider.overrideWith((ref) => state())],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: const Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(width: 720, child: StepMoney()),
            ),
          ),
        ),
      ),
    ),
  );

  await tester.pump();
}

void _expectFigures({
  required String payout,
  required String fee,
  required String percent,
}) {
  expect(find.text(r'$10 + $10'), findsOneWidget);
  expect(find.text(r'$20'), findsOneWidget);
  expect(find.text(payout), findsOneWidget);
  expect(
    find.text('− $fee platform fee ($percent% of the winnings)'),
    findsOneWidget,
  );
}

/// The money diagram computes every figure from one example stake and the
/// rate the server charges, read off the onboarding state (EG-769). It used to
/// hardcode them, and the payout and the fee under it told different stories.
void main() {
  testWidgets('the diagram computes its fee and payout from the server rate', (
    tester,
  ) async {
    await _pump(
      tester,
      () async => const OnboardingState(
        completed: false,
        links: [],
        settlementRakeBps: 700,
      ),
    );

    _expectFigures(payout: r'$19.30', fee: r'$0.70', percent: '7');
  });

  testWidgets('while the rate loads the diagram shows the default rate', (
    tester,
  ) async {
    await _pump(tester, () => Completer<OnboardingState>().future);

    _expectFigures(payout: r'$19.50', fee: r'$0.50', percent: '5');
  });

  testWidgets('a state that could not be read shows the default rate', (
    tester,
  ) async {
    await _pump(tester, () => Future.error(StateError('offline')));
    await tester.pump(const Duration(milliseconds: 16));

    _expectFigures(payout: r'$19.50', fee: r'$0.50', percent: '5');
  });

  testWidgets('a state without a rate shows the default rate', (tester) async {
    await _pump(
      tester,
      () async => const OnboardingState(completed: false, links: []),
    );

    _expectFigures(payout: r'$19.50', fee: r'$0.50', percent: '5');
  });

  testWidgets('the money step says a withdrawal needs a one-time ID check, in '
      'one line (EG-845)', (tester) async {
    await _pump(
      tester,
      () async => const OnboardingState(completed: false, links: []),
    );

    final line = find.text(
      'Winnings reach your balance the moment the game ends. Withdrawals '
      'require a one-time ID check.',
    );

    expect(line, findsOneWidget);
    expect(tester.getSize(line).height, greaterThan(0));
  });
}
