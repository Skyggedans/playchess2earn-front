import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/recording/integration/providers.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/brand_mark.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_menu.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_scaffold.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_tab_bar.dart';

const _withdrawnGame =
    'You stopped sharing your screen, so your game left the lobby. If it had '
    'a stake, the stake is back on your balance.';

GoRouter _buildRouter({bool hasOwnBottomBar = false}) => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => MainScaffold(
        hasOwnBottomBar: hasOwnBottomBar,
        child: const SizedBox.shrink(),
      ),
    ),
  ],
);

Future<void> _pumpAt(
  WidgetTester tester,
  double width, {
  bool hasOwnBottomBar = false,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _buildRouter(hasOwnBottomBar: hasOwnBottomBar);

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
    expect(find.byType(BrandMark), findsOneWidget);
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

    expect(find.byType(BrandMark), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the smallest phone drops the word, not the mark', (
    tester,
  ) async {
    await _pumpAt(tester, 360);

    expect(find.byType(BrandMark), findsOneWidget);
    expect(find.textContaining('hess'), findsNothing);
    expect(tester.takeException(), isNull);
  });

  testWidgets('a phone gets the app\'s bottom navigation', (tester) async {
    await _pumpAt(tester, 390);

    // Nothing asserted this before, so the regression that deletes the phone's
    // navigation outright was uncovered in both directions.
    expect(find.byType(MainTabBar), findsOneWidget);
  });

  testWidgets('a page with its own bottom bar does not get a second one', (
    tester,
  ) async {
    await _pumpAt(tester, 390, hasOwnBottomBar: true);

    expect(find.byType(MainTabBar), findsNothing);
  });

  testWidgets('a tablet never had one to decline', (tester) async {
    await _pumpAt(tester, 834);

    expect(find.byType(MainTabBar), findsNothing);
  });

  testWidgets('the shell says why a waiting table left the lobby, whatever '
      'page is under it', (tester) async {
    // The share can stop on any page — the browser's own "Stop sharing" bar is
    // not part of the app — so the sentence is the shell's to say, not a
    // page's. The notice mounted on its own proves nothing about that.
    await _pumpAt(tester, 1440);

    expect(find.byType(CaptureWithdrawnNotice), findsOneWidget);

    ProviderScope.containerOf(
      tester.element(find.byType(MainScaffold)),
    ).read(captureWithdrawnProvider.notifier).announce(.lobbyGame);
    await tester.pump();

    expect(find.text(_withdrawnGame), findsOneWidget);
  });
}
