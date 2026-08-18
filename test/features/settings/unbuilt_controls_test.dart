import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/sessions_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/payments_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/security_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

/// Settings must not dress an unbuilt feature as a working one: a switch that
/// flips and protects nothing, or a badge asserting a check that never ran,
/// is read by the player as a guarantee about their account and their money.
Future<void> _pump(WidgetTester tester, Widget section) async {
  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        activeSessionsProvider.overrideWith((ref) async => <ActiveSession>[]),
        walletAutoWithdrawalProvider.overrideWith(
          (ref) async => const WalletAutoWithdrawal(
            isEnabled: false,
            minThresholdUsd: 5,
            availableAddresses: [],
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          home: Scaffold(body: SingleChildScrollView(child: section)),
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();
}

void main() {
  testWidgets('2FA is named as unbuilt, never offered as a switch', (
    tester,
  ) async {
    await _pump(tester, const SecuritySection());

    expect(find.byType(SettingsToggle), findsNothing);
    expect(find.text('Two-factor authentication'), findsOneWidget);
    expect(find.text('Coming soon'), findsNWidgets(2));
  });

  testWidgets('the security copy claims no rule that is not enforced', (
    tester,
  ) async {
    // It used to read "Required for withdrawals over $50" — no such check runs.
    await _pump(tester, const SecuritySection());

    expect(find.textContaining('Required for withdrawals'), findsNothing);
  });

  testWidgets('changing a password is not offered by a dead button', (
    tester,
  ) async {
    await _pump(tester, const SecuritySection());

    expect(find.text('Change password'), findsNothing);
  });

  testWidgets('payments claims no KYC, because there is no KYC', (
    tester,
  ) async {
    await _pump(tester, PaymentsSection(onOpenResponsiblePlay: () {}));

    expect(find.byType(SettingsChip), findsNothing);
    expect(find.textContaining('KYC'), findsNothing);
  });
}
