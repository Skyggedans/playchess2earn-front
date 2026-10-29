import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/home/presentation/blocks/blocks.dart';
import 'package:playchess2earn/src/features/home/presentation/pages/home_page.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';

/// The lobby's footer is one of the two ways into the landing, which is the
/// "about the project" page now that the lobby is the front door. Its About
/// entry used to unfold the mission band on this page; the landing tells that
/// story in full, so that is where it goes.
Future<GoRouter> _pump(WidgetTester tester) async {
  tester.view.physicalSize = const Size(1280, 900);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const Scaffold(body: HomePage()),
      ),
      GoRoute(
        path: '/welcome',
        builder: (_, _) => const Scaffold(body: Text('about-the-project')),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [currentUserProvider.overrideWith((ref) async => null)],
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

  await tester.pump(const Duration(milliseconds: 100));

  return router;
}

void main() {
  testWidgets('the footer\'s About entry opens the landing', (tester) async {
    final router = await _pump(tester);

    final about = find.descendant(
      of: find.byType(FooterBlock),
      matching: find.text(t.home.footer.aboutMission),
    );

    await tester.ensureVisible(about);
    await tester.pump();

    await tester.tap(about);
    await tester.pump();

    expect(router.routerDelegate.currentConfiguration.uri.path, '/welcome');
  });
}
