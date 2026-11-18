import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/presentation/pages/reset_password_page.dart';

const _mismatch = "Passwords don't match yet.";
const _password = 'Str0ng!Passw0rd';

Future<Finder> _pump(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(1000, 1600));
  addTearDown(() => tester.binding.setSurfaceSize(null));

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const ResetPasswordPage(token: 'token'),
      ),
    ],
  );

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

  return find.byType(TextField);
}

void main() {
  testWidgets('an untouched confirm field says nothing yet', (tester) async {
    final fields = await _pump(tester);

    await tester.enterText(fields.at(0), _password);
    await tester.pump();

    expect(find.text(_mismatch), findsNothing);
  });

  testWidgets('a confirm field that differs must say so while typing, not '
      'only on a submit the disabled button never allows', (tester) async {
    final fields = await _pump(tester);

    await tester.enterText(fields.at(0), _password);
    await tester.enterText(fields.at(1), 'Str0ng');
    await tester.pump();

    expect(find.text(_mismatch), findsOneWidget);

    await tester.enterText(fields.at(1), _password);
    await tester.pump();

    expect(find.text(_mismatch), findsNothing);
  });

  testWidgets('changing the new password re-checks a touched confirm field', (
    tester,
  ) async {
    final fields = await _pump(tester);

    await tester.enterText(fields.at(0), _password);
    await tester.enterText(fields.at(1), _password);
    await tester.pump();

    expect(find.text(_mismatch), findsNothing);

    await tester.enterText(fields.at(0), '${_password}x');
    await tester.pump();

    expect(find.text(_mismatch), findsOneWidget);
  });
}
