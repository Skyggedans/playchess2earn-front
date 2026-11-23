import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/settings/application/sessions_provider.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/domain/entities/active_session.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/game_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/payments_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/security_section.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_card.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/settings_toggle.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

import '../../support/settings_fixture.dart';

/// Settings are a signed-in player's: signed out, none are fetched.
const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

/// Settings must not dress an unbuilt feature as a working one: a switch that
/// flips and protects nothing, or a badge asserting a check that never ran,
/// is read by the player as a guarantee about their account and their money.
Future<void> _pump(
  WidgetTester tester,
  Widget section, {
  List<String>? visited,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    initialLocation: '/',
    routes: [
      GoRoute(path: '/', builder: (context, state) => section),
      GoRoute(
        path: '/:rest',
        builder: (context, state) {
          visited?.add(state.uri.path);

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
}

void main() {
  testWidgets('2FA is named as unbuilt, never offered as a switch', (
    tester,
  ) async {
    await _pump(tester, const SecuritySection());

    expect(find.byType(SettingsToggle), findsNothing);
    expect(find.text('Two-factor authentication'), findsOneWidget);
    // One, not two: the password row next to it is no longer unbuilt.
    expect(find.text('Coming soon'), findsOneWidget);
  });

  testWidgets('the security copy claims no rule that is not enforced', (
    tester,
  ) async {
    // It used to read "Required for withdrawals over $50" — no such check runs.
    await _pump(tester, const SecuritySection());

    expect(find.textContaining('Required for withdrawals'), findsNothing);
  });

  // The inverse of what this used to assert. The row said "Coming soon" on the
  // strength of a comment claiming there was no backend — while the reset flow
  // had endpoints, use cases and two pages, and only this row failed to link to
  // it. Saying a built thing is unbuilt is the same lie as the reverse.
  testWidgets('changing a password goes to the flow that exists', (
    tester,
  ) async {
    final visited = <String>[];

    await _pump(tester, const SecuritySection(), visited: visited);

    await tester.tap(find.text('Change password'));
    await tester.pumpAndSettle();

    expect(visited, ['/forgot-password']);
  });

  // The inverse of what this used to assert: the row was named unbuilt while
  // the app had no audio at all. The board makes sounds now (EG-733), so the
  // row offers what is built — a set, a volume and a preview (EG-801) — and
  // calling it "Coming soon" would be the same lie as the reverse.
  testWidgets('sounds are offered as built, not named as coming soon', (
    tester,
  ) async {
    await _pump(tester, const GameSection());

    expect(find.text('Sounds'), findsOneWidget);
    expect(find.text('Coming soon'), findsNothing);
    // Premove, auto-queen, the resign confirmation and "Spectators can see
    // me" all do something, and all stay switches.
    expect(find.byType(SettingsToggle), findsNWidgets(4));
  });

  // The inverse of what this used to assert, for the same reason the password
  // row flipped: identity verification has a backend now — `/kyc`, a standing,
  // a page and a reviewer — and a card that hides a built check is as much a
  // lie as a badge asserting one that never ran. It says what is true of the
  // account rather than "verified".
  testWidgets('payments names the verification standing in its header', (
    tester,
  ) async {
    await _pump(tester, PaymentsSection(onOpenResponsiblePlay: () {}));

    expect(find.byType(SettingsChip), findsOneWidget);
    expect(find.text('Not verified'), findsOneWidget);
  });
}
