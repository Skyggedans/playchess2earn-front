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
import 'package:playchess2earn/src/core/i18n/widgets/language_picker.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/brand_mark.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_scaffold.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/bundled_fonts.dart';

const _viewer = User(id: 7, email: 'zoe@example.com', nickname: 'zoe');

class _SignedOut extends AuthController {
  @override
  FutureOr<User?> build() => null;
}

class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => _viewer;
}

/// A signed-out visitor inside the app shell — the lobby, Watch, the players,
/// the tournaments — had no way to change the site language: only the
/// landing's own nav and the signed-in account menu offered it (EG-826).
Future<void> _pump(
  WidgetTester tester,
  double width, {
  bool isSignedIn = false,
  Locale? locale,
}) async {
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
        currentUserProvider.overrideWith(
          (ref) async => isSignedIn ? _viewer : null,
        ),
        authControllerProvider.overrideWith(
          isSignedIn ? _SignedIn.new : _SignedOut.new,
        ),
        isRealMoneyAllowedProvider.overrideWithValue(false),
        runningGamesProvider.overrideWith((ref) => Stream.value(IList())),
      ],
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          locale: locale,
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
}

void main() {
  setUpAll(loadBundledFonts);

  final globe = find.byKey(E2eKeys.shellLanguage);

  for (final width in [390.0, 1440.0]) {
    testWidgets('at $width a guest finds the language beside Sign in', (
      tester,
    ) async {
      await _pump(tester, width);

      expect(tester.takeException(), isNull);
      expect(globe, findsOneWidget);
      expect(find.byKey(E2eKeys.signInEntry), findsOneWidget);
      expect(tester.getRect(globe).right, lessThanOrEqualTo(width));
      expect(
        tester.getRect(find.byKey(E2eKeys.signInEntry)).right,
        lessThanOrEqualTo(width),
      );
      // The mark is not shrunk to make the room: the title is a
      // FittedBox(scaleDown), so an over-full bar would only show here.
      expect(
        tester.getRect(find.byType(BrandMark)).width,
        moreOrLessEquals(
          BrandMark.defaultSize * GlobalUiScale.factor,
          epsilon: 0.5,
        ),
      );

      await tester.tap(globe);
      await tester.pumpAndSettle();

      expect(find.byType(LanguagePickerDialog), findsOneWidget);
    });
  }

  testWidgets('the globe is named for a screen reader', (tester) async {
    await _pump(tester, 390);

    expect(
      find.descendant(of: globe, matching: find.byType(Tooltip)).evaluate(),
      isEmpty,
    );
    expect(
      find
          .ancestor(of: globe, matching: find.byType(Tooltip))
          .evaluate()
          .map((e) => (e.widget as Tooltip).message),
      contains(t.common.language.title),
    );
  });

  testWidgets('a signed-in player keeps the account menu entry only', (
    tester,
  ) async {
    await _pump(tester, 390, isSignedIn: true);

    expect(globe, findsNothing);
  });

  testWidgets("the guest's drawer names the language and opens the picker", (
    tester,
  ) async {
    await _pump(tester, 390);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    final row = find.byKey(E2eKeys.drawerLanguage);

    expect(row, findsOneWidget);
    expect(find.text('Language · English'), findsOneWidget);

    await tester.tap(row);
    await tester.pumpAndSettle();

    expect(find.byType(LanguagePickerDialog), findsOneWidget);
  });

  testWidgets('right to left, the globe sits beside Sign in on the far side', (
    tester,
  ) async {
    await _pump(tester, 390, locale: const Locale('ar'));

    expect(tester.takeException(), isNull);
    expect(globe, findsOneWidget);
    expect(
      tester.getRect(globe).left,
      greaterThan(tester.getRect(find.byKey(E2eKeys.signInEntry)).right - 1),
    );
  });
}
