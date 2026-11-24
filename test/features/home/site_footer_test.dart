import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/content/integration/pages.dart';
import 'package:playchess2earn/src/features/geo/application/geo_provider.dart';
import 'package:playchess2earn/src/features/geo/domain/entities/geo_status.dart';
import 'package:playchess2earn/src/features/geo/integration/pages.dart';
import 'package:playchess2earn/src/features/legal/integration/pages.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/integration/pages.dart';

/// The public reading pages, each at its own address, and the one place every
/// footer link can land: a marker naming the path it reached.
final _pages = <String, Widget>{
  '/contact': const ContactPage(),
  '/careers': const CareersPage(),
  '/blog': const BlogPage(),
  '/blog/how-playinchess-was-built': const BlogPostPage(
    slug: 'how-playinchess-was-built',
  ),
  '/variants': const VariantsGuidePage(),
  '/terms': const TermsPage(),
  '/privacy': const PrivacyPage(),
  '/fair-play': const FairPlayPage(),
  '/eligible-jurisdictions': const EligibleJurisdictionsPage(),
};

GoRouter _router(String initial) => GoRouter(
  initialLocation: initial,
  routes: [
    for (final MapEntry(key: path, value: page) in _pages.entries)
      GoRoute(
        path: path,
        builder: (_, _) => Scaffold(body: page),
      ),
    GoRoute(path: '/', builder: (_, _) => const Text('reached /')),
    GoRoute(
      path: '/:rest',
      builder: (_, state) => Text('reached /${state.pathParameters['rest']}'),
    ),
  ],
);

Future<GoRouter> _pump(
  WidgetTester tester,
  String location, {
  double width = 1280,
}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _router(location);

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        currentUserProvider.overrideWith((ref) async => null),
        geoJurisdictionsProvider.overrideWith(
          (ref) async => const GeoJurisdictions(
            allowed: [],
            freePlayOnly: [],
            blocked: [],
            openByDefault: true,
          ),
        ),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          builder: (context, shell) => GlobalUiScale(child: shell!),
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump(const Duration(milliseconds: 100));

  return router;
}

void main() {
  final t = AppLocale.en.buildSync().home.footer;

  for (final path in _pages.keys) {
    testWidgets('$path ends on the site footer, and it fits a phone', (
      tester,
    ) async {
      await _pump(tester, path, width: 390);

      expect(tester.takeException(), isNull);
      expect(find.text(t.copyright), findsOneWidget);
      expect(find.text(t.colLegal.toUpperCase()), findsOneWidget);
    });
  }

  for (final (label, target) in [
    (t.lobby, '/'),
    (t.createGame, '/'),
    (t.careers, '/careers'),
    (t.terms, '/terms'),
    (t.watchLive, '/watch'),
    (t.licensing, '/eligible-jurisdictions'),
  ]) {
    testWidgets('the footer\'s $label leads to $target', (tester) async {
      final router = await _pump(tester, '/contact');

      final link = find.text(label).last;

      await tester.ensureVisible(link);
      await tester.pump();
      await tester.tap(link);
      await tester.pump(const Duration(milliseconds: 100));

      expect(router.state.uri.path, target);
    });
  }
}
