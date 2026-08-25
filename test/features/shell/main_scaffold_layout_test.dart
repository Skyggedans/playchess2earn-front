import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/brand_pawn.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_menu.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_scaffold.dart';

GoRouter _buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const MainScaffold(child: SizedBox.shrink()),
    ),
  ],
);

Future<void> _pumpAt(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _buildRouter();

  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        routerProvider.overrideWithValue(router),
        currentUserProvider.overrideWith((ref) async => null),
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

  await tester.pump(const Duration(milliseconds: 100));
}

void main() {
  testWidgets('a desktop keeps the inline menu and the full wordmark', (
    tester,
  ) async {
    await _pumpAt(tester, 1440);

    expect(find.byType(MainMenu), findsOneWidget);
    expect(find.byType(BrandPawn), findsOneWidget);
    expect(find.textContaining('hess'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('below the desktop rung the menu becomes a burger', (
    tester,
  ) async {
    await _pumpAt(tester, Breakpoints.desktop);

    expect(find.byType(MainMenu), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone keeps the brand mark, wordmark and all', (tester) async {
    // The wordmark used to take the mark with it below 650, leaving every
    // phone and small tablet with an unbranded bar.
    await _pumpAt(tester, 390);

    expect(find.byType(BrandPawn), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the smallest phone drops the word, not the mark', (
    tester,
  ) async {
    await _pumpAt(tester, 360);

    expect(find.byType(BrandPawn), findsOneWidget);
    expect(find.textContaining('hess'), findsNothing);
    expect(tester.takeException(), isNull);
  });
}
