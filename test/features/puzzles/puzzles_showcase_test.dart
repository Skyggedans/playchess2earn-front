import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/puzzles/application/puzzles_provider.dart';
import 'package:playchess2earn/src/features/puzzles/presentation/pages/puzzles_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// Pumps `/puzzles` signed out behind a real [GoRouter]. The sign-in and
/// sign-up destinations are markers, so a test can tell arrival apart from the
/// page merely re-rendering. [onHubRead] fires if the page asks for the hub —
/// the one call a guest must never make, since the hub is a player's own.
Future<void> _pumpSignedOut(
  WidgetTester tester, {
  required VoidCallback onHubRead,
  double width = 1400,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = GoRouter(
    initialLocation: '/puzzles',
    routes: [
      GoRoute(
        path: '/puzzles',
        builder: (_, _) => const Scaffold(body: PuzzlesPage()),
      ),
      GoRoute(
        path: '/signin',
        builder: (_, state) => Scaffold(
          body: Text('signin from ${state.uri.queryParameters['from']}'),
        ),
      ),
      GoRoute(
        path: '/signup',
        builder: (_, _) => const Scaffold(body: Text('signup')),
      ),
    ],
  );

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        puzzleHubProvider.overrideWith((ref) async {
          onHubRead();

          throw StateError('a guest has no hub');
        }),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          builder: (context, shell) => GlobalUiScale(child: shell),
          routerConfig: router,
        ),
      ),
    ),
  );
  await tester.pump(const Duration(milliseconds: 16));
  await tester.pump(const Duration(milliseconds: 200));
}

void main() {
  group('signed-out /puzzles (EG-881)', () {
    test('the guard lets a guest onto /puzzles but not into a session', () {
      // The hub used to bounce a guest to the full-bleed sign-in, swapping the
      // whole header out from under them on a menu click. The showcase stays
      // in the shell; a session is still somebody's own.
      expect(
        resolveRedirect(
          location: '/puzzles',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        isNull,
      );
      expect(
        resolveRedirect(
          location: '/puzzles/s-1',
          isLoading: false,
          isSignedIn: false,
          needsOnboarding: false,
        ),
        '/signin?from=%2Fpuzzles%2Fs-1',
      );
    });

    testWidgets(
      'a guest sees what puzzles are, every mode, and never the hub',
      (tester) async {
        var hubReads = 0;

        await _pumpSignedOut(tester, onHubRead: () => hubReads++);

        final t = AppLocale.en.translations.puzzles;

        expect(
          find.textContaining(t.hero.titleAccent, findRichText: true),
          findsOneWidget,
        );
        expect(find.text(t.hero.subtitle), findsOneWidget);

        for (final name in [
          t.modes.free.name,
          t.modes.duel.name,
          t.modes.tournament.name,
          t.modes.rush.name,
          t.modes.race.name,
        ]) {
          expect(find.text(name), findsOneWidget, reason: name);
        }

        expect(find.text(t.guest.signIn), findsOneWidget);
        expect(hubReads, 0);
      },
    );

    testWidgets('its sign-in call returns the guest to /puzzles afterwards', (
      tester,
    ) async {
      await _pumpSignedOut(tester, onHubRead: () {});

      await tester.tap(
        find.text(AppLocale.en.translations.puzzles.guest.signIn),
      );
      await tester.pumpAndSettle();

      expect(find.text('signin from /puzzles'), findsOneWidget);
    });

    testWidgets('its second call opens sign-up', (tester) async {
      await _pumpSignedOut(tester, onHubRead: () {});

      await tester.tap(
        find.text(AppLocale.en.translations.puzzles.guest.createAccount),
      );
      await tester.pumpAndSettle();

      expect(find.text('signup'), findsOneWidget);
    });

    testWidgets('the showcase fits a phone without overflowing', (
      tester,
    ) async {
      await _pumpSignedOut(tester, onHubRead: () {}, width: 390);

      expect(tester.takeException(), isNull);
      expect(
        find.text(AppLocale.en.translations.puzzles.guest.signIn),
        findsOneWidget,
      );
    });
  });
}
