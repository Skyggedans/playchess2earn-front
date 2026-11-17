import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signup_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/auth_scaffold.dart';

/// The sign-up page and the two documents it asks you to agree to, each a page
/// that names itself.
GoRouter _buildRouter() => GoRouter(
  routes: [
    GoRoute(path: '/', builder: (_, _) => const SignUpPage()),
    for (final path in const ['/terms', '/privacy', '/eligible-jurisdictions'])
      GoRoute(
        path: path,
        builder: (_, state) => Scaffold(body: Text('page $path')),
      ),
  ],
);

Future<GoRouter> _pump(WidgetTester tester) async {
  // Single-column and tall, so the consent boxes and the footnote are on
  // screen together.
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = _buildRouter();

  addTearDown(router.dispose);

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

  await tester.pump();

  return router;
}

FinderBase<TextRangeContext> _inLegalNote(String text) =>
    find.textRange.ofSubstring(text, descendentOf: find.byType(AuthLegalNote));

FinderBase<TextRangeContext> _inConsent(String text) => find.textRange
    .ofSubstring(text, descendentOf: find.byKey(E2eKeys.signUpAgreeTerms));

void main() {
  for (final (label, path) in const [
    ('Terms', '/terms'),
    ('Privacy', '/privacy'),
  ]) {
    testWidgets('the footnote\'s $label opens $path', (tester) async {
      final router = await _pump(tester);

      await tester.tapOnText(_inLegalNote(label));
      await tester.pumpAndSettle();

      expect(router.routerDelegate.currentConfiguration.uri.path, path);
      expect(find.text('page $path'), findsOneWidget);
    });
  }

  for (final (label, path) in const [
    ('Terms & Conditions', '/terms'),
    ('Privacy Policy', '/privacy'),
  ]) {
    testWidgets('the consent line\'s $label opens $path over the form', (
      tester,
    ) async {
      await _pump(tester);

      await tester.tapOnText(_inConsent(label));
      await tester.pumpAndSettle();

      // Pushed, not gone to: the half-filled form is still underneath, for
      // when the reader comes back.
      expect(find.text('page $path'), findsOneWidget);
      expect(find.byType(SignUpPage, skipOffstage: false), findsOneWidget);
    });
  }

  testWidgets('reading a document is not agreeing to it', (tester) async {
    final router = await _pump(tester);

    await tester.tapOnText(_inConsent('Terms & Conditions'));
    await tester.pumpAndSettle();

    router.pop();
    await tester.pumpAndSettle();

    // The consent box is still empty: the tick shows only once it is checked.
    final tick = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(E2eKeys.signUpAgreeTerms),
        matching: find.byIcon(Icons.check),
      ),
    );

    expect(tick.color, Colors.transparent);
  });

  testWidgets('the rest of the consent line still ticks the box', (
    tester,
  ) async {
    await _pump(tester);

    await tester.tapOnText(_inConsent('I agree to the'));
    await tester.pump();

    final tick = tester.widget<Icon>(
      find.descendant(
        of: find.byKey(E2eKeys.signUpAgreeTerms),
        matching: find.byIcon(Icons.check),
      ),
    );

    expect(tick.color, isNot(Colors.transparent));
  });
}
