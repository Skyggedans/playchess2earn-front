import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_logo.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_scaffold.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/bundled_fonts.dart';

class _SignedOut extends AuthController {
  @override
  FutureOr<User?> build() => null;
}

/// On a phone the drawer covered all but a 28 px sliver of the page and had
/// no close control, so somebody who opened it and changed their mind had no
/// visible way out (EG-838).
Future<void> _openDrawer(WidgetTester tester, double width) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => const MainScaffold(child: SizedBox.shrink()),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        routerProvider.overrideWithValue(router),
        currentUserProvider.overrideWith((ref) async => null),
        authControllerProvider.overrideWith(_SignedOut.new),
        isRealMoneyAllowedProvider.overrideWithValue(false),
        runningGamesProvider.overrideWith((ref) => Stream.value(IList())),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLanguage.supportedLocales,
          builder: (context, shell) => GlobalUiScale(child: shell),
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
}

void main() {
  setUpAll(loadBundledFonts);

  final close = find.byKey(E2eKeys.drawerClose);

  for (final width in [360.0, 390.0, 430.0]) {
    testWidgets('at $width the drawer has a close button that closes it', (
      tester,
    ) async {
      await _openDrawer(tester, width);

      expect(tester.takeException(), isNull);
      expect(close, findsOneWidget);

      final drawer = tester.getRect(find.byType(Drawer));
      final button = tester.getRect(close);
      final logo = tester.getRect(
        find.descendant(
          of: find.byType(Drawer),
          matching: find.byType(MainLogo),
        ),
      );

      // Inside the panel, at its far edge, level with the wordmark.
      expect(button.right, lessThanOrEqualTo(drawer.right));
      expect(button.left, greaterThan(logo.right));
      expect(button.center.dy, moreOrLessEquals(logo.center.dy, epsilon: 2));
      // A real tap target, not a glyph.
      expect(tester.getSize(close).width, greaterThanOrEqualTo(40));

      await tester.tap(close);
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsNothing);
    });

    testWidgets('at $width a clear strip of the page stays visible to tap', (
      tester,
    ) async {
      await _openDrawer(tester, width);

      // Both sides in window pixels: getRect is scaled, as is the view width.
      expect(
        width - tester.getRect(find.byType(Drawer)).right,
        greaterThanOrEqualTo(width * 0.18),
      );

      await tester.tapAt(Offset(width - 10, 400));
      await tester.pumpAndSettle();

      expect(find.byType(Drawer), findsNothing);
    });
  }

  testWidgets('the close button is named for a screen reader', (tester) async {
    await _openDrawer(tester, 390);

    expect(
      find
          .ancestor(of: close, matching: find.byType(Tooltip))
          .evaluate()
          .followedBy(
            find
                .descendant(of: close, matching: find.byType(Tooltip))
                .evaluate(),
          )
          .map((e) => (e.widget as Tooltip).message),
      contains('Close'),
    );
  });
}
