import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/features/kyc/application/kyc_provider.dart';
import 'package:playchess2earn/src/features/kyc/domain/entities/kyc.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/notifications_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/payments_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

import '../../support/settings_fixture.dart';

/// The mockup fills both of these card headers' trailing slot: Payments with
/// the verification standing, Notifications with the way into the centre the
/// matrix governs. An empty slot is not a neutral omission — the player asking
/// "can I withdraw?" reads Payments and has to go looking elsewhere.
const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

final _kyc = AppLocale.en.buildSync().kyc;
final _t = AppLocale.en.buildSync().settings;

KycStanding _standing(KycStatus status) => KycStanding(
  status: status,
  isVerified: status == .approved,
  reviewEtaHours: 24,
  canSubmit: status != .inReview,
  maxDocumentBytes: 5 << 20,
);

Future<List<String>> _pump(
  WidgetTester tester,
  Widget section, {
  KycStatus kycStatus = KycStatus.notStarted,
}) async {
  final visited = <String>[];

  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(
        path: '/',
        builder: (context, state) => Scaffold(body: section),
      ),
      GoRoute(
        path: '/:rest',
        builder: (context, state) {
          visited.add(state.uri.path);

          return const Scaffold(body: Text('destination'));
        },
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => _player),
        settingsRepositoryProvider.overrideWithValue(StubSettingsRepository()),
        kycStandingProvider.overrideWith((ref) async => _standing(kycStatus)),
        walletAutoWithdrawalProvider.overrideWith(
          (ref) async => const WalletAutoWithdrawal(
            isEnabled: false,
            minThresholdUsd: 5,
            availableAddresses: [],
          ),
        ),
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

  await tester.pumpAndSettle();

  return visited;
}

void main() {
  group('the Payments header', () {
    testWidgets('carries the verification standing', (tester) async {
      await _pump(
        tester,
        PaymentsSection(onOpenResponsiblePlay: () {}),
        kycStatus: .approved,
      );

      expect(find.byType(SettingsChip), findsOneWidget);
      expect(
        tester.widget<SettingsChip>(find.byType(SettingsChip)).color,
        Palette.green,
      );
      expect(
        find.descendant(
          of: find.byType(SettingsChip),
          matching: find.text(_kyc.settingsApproved),
        ),
        findsOneWidget,
      );
    });

    // Not "verified or silent": the player who cannot withdraw is the one who
    // most needs the answer, and the chip they get says so in its own colour.
    testWidgets('says so when the account is not verified', (tester) async {
      await _pump(tester, PaymentsSection(onOpenResponsiblePlay: () {}));

      expect(
        find.descendant(
          of: find.byType(SettingsChip),
          matching: find.text(_kyc.settingsNotStarted),
        ),
        findsOneWidget,
      );
    });

    testWidgets('colours the chip by the standing', (tester) async {
      await _pump(
        tester,
        PaymentsSection(onOpenResponsiblePlay: () {}),
        kycStatus: .rejected,
      );

      final chip = tester.widget<SettingsChip>(find.byType(SettingsChip));

      expect(chip.text, _kyc.settingsRejected);
      expect(chip.color, Palette.red);
    });
  });

  group('the Notifications header', () {
    testWidgets('links to the centre the matrix governs', (tester) async {
      final visited = await _pump(tester, const NotificationsSection());

      expect(find.text(_t.notifications.previewCenter), findsOneWidget);

      await tester.tap(find.text(_t.notifications.previewCenter));
      await tester.pumpAndSettle();

      expect(visited, ['/notifications']);
    });
  });
}
