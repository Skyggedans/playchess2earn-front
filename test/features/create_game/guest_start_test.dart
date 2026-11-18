import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/create_game/presentation/sections/sections.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/recording/application/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_capture.dart';

/// The lobby is the front door for guests too, and the form beside it was only
/// ever drawn for a signed-in player. A guest has no balance and no account to
/// post a game under: both actions take them to sign-in, which brings them back
/// to the lobby, and the "add funds" shortfall — a sentence about a wallet they
/// do not have — is not shown to them at all.
///
/// The draft is a staked Full one, so a signed-in press would ask for the
/// screen, the camera and the microphone first: a guest's must ask nothing.
Future<GoRouter> _pump(
  WidgetTester tester, {
  User? user,
  FakeCaptureDevices? devices,
}) async {
  await tester.binding.setSurfaceSize(const Size(900, 1200));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(
          body: SizedBox(
            width: 460,
            child: StartGameSection(
              game: Game.defaults().copyWith(
                bet: Money.fromNum(10, isoCode: 'USDT'),
              ),
              balance: 0,
              onAddFunds: (_) {},
            ),
          ),
        ),
      ),
      GoRoute(
        path: '/signin',
        builder: (_, state) => Scaffold(
          body: Text('sign-in from ${state.uri.queryParameters['from']}'),
        ),
      ),
      GoRoute(
        path: '/play',
        builder: (_, _) => const Scaffold(body: Text('matchmaking')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => user),
        captureDevicesRepositoryProvider.overrideWithValue(
          devices ?? FakeCaptureDevices(),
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

  return router;
}

void main() {
  final cg = t.home.cg;

  testWidgets('a guest is offered the game, not a wallet top-up', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(cg.start), findsOneWidget);
    expect(find.text(t.matchmaking.entry.quickPair), findsOneWidget);
    expect(find.text(t.lobby.balanceCard.addFunds), findsNothing);
    expect(
      find.textContaining(cg.addAndPlaySuffix, findRichText: true),
      findsNothing,
    );
  });

  testWidgets('a guest starting a game is sent to sign-in and back', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text(cg.start));
    await tester.pumpAndSettle();

    expect(find.text('sign-in from /'), findsOneWidget);
  });

  testWidgets('a guest looking for an opponent is sent to sign-in and back', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tap(find.text(t.matchmaking.entry.quickPair));
    await tester.pumpAndSettle();

    expect(find.text('sign-in from /'), findsOneWidget);
  });

  testWidgets(
    'a guest starting a Full game is sent to sign-in without a prompt',
    (tester) async {
      final devices = FakeCaptureDevices();

      await _pump(tester, devices: devices);

      await tester.tap(find.text(cg.start));
      await tester.pumpAndSettle();

      expect(find.text('sign-in from /'), findsOneWidget);
      expect(devices.asked, isEmpty);
    },
  );

  testWidgets(
    'a guest looking for an opponent at a Full table is sent to sign-in without a prompt',
    (tester) async {
      final devices = FakeCaptureDevices();

      await _pump(tester, devices: devices);

      await tester.tap(find.text(t.matchmaking.entry.quickPair));
      await tester.pumpAndSettle();

      expect(find.text('sign-in from /'), findsOneWidget);
      expect(devices.asked, isEmpty);
    },
  );

  testWidgets('a signed-in player short of the stake still sees the top-up', (
    tester,
  ) async {
    await _pump(tester, user: const User(id: 7, nickname: 'winged004'));

    expect(
      find.textContaining(cg.addAndPlaySuffix, findRichText: true),
      findsOneWidget,
    );
  });
}
