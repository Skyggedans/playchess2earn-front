import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/signup_page.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/consent_checkbox.dart';

GoRouter _buildRouter() => GoRouter(
  routes: [GoRoute(path: '/', builder: (_, _) => const SignUpPage())],
);

Future<void> _pump(WidgetTester tester, GoRouter router) async {
  // Tall surface (width <= tablet keeps it single-column, no right rail) so the
  // whole form — including the consent boxes and CTA — is on-screen and tappable.
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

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
}

double _ctaOpacity(WidgetTester tester) => tester
    .widget<Opacity>(
      find
          .ancestor(
            of: find.text('Create account'),
            matching: find.byType(Opacity),
          )
          .first,
    )
    .opacity;

void main() {
  testWidgets('Create account CTA is gated on both consent checkboxes', (
    tester,
  ) async {
    await _pump(tester, _buildRouter());

    // Disabled → the pressable button renders at 45% opacity.
    expect(_ctaOpacity(tester), 0.45);

    await tester.tap(find.byType(ConsentCheckbox).at(0));
    await tester.pump();

    // One box is not enough.
    expect(_ctaOpacity(tester), 0.45);

    await tester.tap(find.byType(ConsentCheckbox).at(1));
    await tester.pump();

    expect(_ctaOpacity(tester), 1.0);
  });

  testWidgets('submitting an invalid e-mail surfaces the validator message', (
    tester,
  ) async {
    await _pump(tester, _buildRouter());

    // Enable the CTA so the tap runs form validation.
    await tester.tap(find.byType(ConsentCheckbox).at(0));
    await tester.tap(find.byType(ConsentCheckbox).at(1));
    await tester.pump();

    await tester.enterText(find.byType(TextField).first, 'not-an-email');
    await tester.tap(find.text('Create account'));
    await tester.pump();

    expect(find.text('Email should contain @ character'), findsOneWidget);
  });
}
