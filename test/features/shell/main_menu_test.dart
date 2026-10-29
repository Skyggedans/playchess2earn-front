import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_menu.dart';

GoRouter _buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const Scaffold(body: MainMenu()),
    ),
    GoRoute(
      path: '/watch',
      builder: (_, _) => const Scaffold(body: Text('watch-hub')),
    ),
    GoRoute(
      path: '/puzzles',
      builder: (_, _) => const Scaffold(body: Text('puzzles-hub')),
    ),
    GoRoute(
      path: '/tournaments',
      builder: (_, _) => const Scaffold(body: Text('tournaments-lobby')),
    ),
    GoRoute(
      path: '/welcome',
      builder: (_, _) => const Scaffold(body: Text('about-the-project')),
    ),
  ],
);

Future<void> _pump(WidgetTester tester, GoRouter router) async {
  await tester.pumpWidget(
    ProviderScope(
      overrides: [routerProvider.overrideWithValue(router)],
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
  testWidgets('the Tournaments link carries the key the e2e test goes by', (
    tester,
  ) async {
    final router = _buildRouter();

    await _pump(tester, router);

    await tester.tap(find.byKey(E2eKeys.navTournaments));
    await tester.pumpAndSettle();

    expect(find.text('tournaments-lobby'), findsOneWidget);
  });

  testWidgets('the Watch menu link opens the Watch hub', (tester) async {
    final router = _buildRouter();

    await _pump(tester, router);

    await tester.tap(find.text('Watch'));
    await tester.pumpAndSettle();

    expect(find.text('watch-hub'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/watch');
  });

  testWidgets('the Puzzles menu link opens the puzzles hub', (tester) async {
    final router = _buildRouter();

    await _pump(tester, router);

    await tester.tap(find.text('Puzzles'));
    await tester.pumpAndSettle();

    expect(find.text('puzzles-hub'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/puzzles');
  });

  testWidgets('the About menu link opens the landing', (tester) async {
    // The landing is the "about the project" page now that the lobby is the
    // front door, and the menu beside the logo is one of its two ways in.
    final router = _buildRouter();

    await _pump(tester, router);

    await tester.tap(find.byTooltip('About'));
    await tester.pumpAndSettle();

    expect(find.text('about-the-project'), findsOneWidget);
    expect(router.routerDelegate.currentConfiguration.uri.path, '/welcome');
  });
}
