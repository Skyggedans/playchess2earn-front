import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/geo/integration/pages.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';

const _status = GeoStatus(
  decision: .blocked,
  countryCode: 'US',
  countryName: 'United States',
  freePlayAvailable: false,
);

/// The wall, with a marker page at each of the two documents it links.
Future<GoRouter> _pump(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(1200, 1400));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const GeoBlockPage(status: _status),
      ),
      for (final path in const ['/terms', '/privacy'])
        GoRoute(
          path: path,
          builder: (_, _) => Scaffold(body: Text('page $path')),
        ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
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

  await tester.pump();

  return router;
}

void main() {
  testWidgets('the footer still says 18+ and play responsibly', (tester) async {
    await _pump(tester);

    expect(
      find.textRange.ofSubstring('18+ · Play responsibly'),
      findsOneWidget,
    );
  });

  for (final (label, path) in const [
    ('Terms', '/terms'),
    ('Privacy', '/privacy'),
  ]) {
    testWidgets('the footer\'s $label must open $path', (tester) async {
      final router = await _pump(tester);

      await tester.tapOnText(find.textRange.ofSubstring(label));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, path);
      expect(find.text('page $path'), findsOneWidget);
    });
  }
}
