import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/bootstrap.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/core/i18n/widgets/language_picker.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/user_account_button.dart';
import 'package:playchess2earn/src/features/settings/application/settings_provider.dart';
import 'package:playchess2earn/src/features/settings/presentation/widgets/sections/game_section.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/settings_fixture.dart';

/// The language picker (EG-804): each language in its own name, a choice
/// applied to the running app at once — direction included — and kept on the
/// device; reachable from the account menu and from Settings → Game.
const _player = User(id: 1, email: 'me@test', nickname: 'winged004');

class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => _player;
}

/// The app's own [ChessApp] over a one-page router whose page opens the
/// picker, so what a choice changes is read off the real MaterialApp.
Future<void> _pumpApp(WidgetTester tester, Widget page) async {
  tester.view.physicalSize = const Size(1440, 1400);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);

  final router = GoRouter(
    routes: [
      GoRoute(
        path: '/',
        builder: (_, _) => Scaffold(body: page),
      ),
    ],
  );

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        routerProvider.overrideWithValue(router),
        currentUserProvider.overrideWith((ref) async => _player),
        authControllerProvider.overrideWith(_SignedIn.new),
        settingsRepositoryProvider.overrideWithValue(StubSettingsRepository()),
      ],
      child: TranslationProvider(child: const ChessApp()),
    ),
  );

  await tester.pumpAndSettle();
}

class _OpensPicker extends StatelessWidget {
  const _OpensPicker();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: TextButton(
        onPressed: () => showLanguagePicker(context),
        child: const Text('open'),
      ),
    );
  }
}

Future<void> _choose(WidgetTester tester, AppLanguage language) async {
  await tester.tap(find.byKey(E2eKeys.languageOption(language.code)));
  await tester.pumpAndSettle();
}

TextDirection _direction(WidgetTester tester, Finder finder) =>
    Directionality.of(tester.element(finder));

void main() {
  // Every translated language is a deferred library; its loadLibrary() only
  // completes on the real event loop, never inside a widget test's fake one,
  // so a choice made in the picker would never land. Loaded once up front.
  setUpAll(LocaleSettings.instance.loadAllLocales);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() async {
    await applyAppLanguage(.en);
  });

  testWidgets('lists every language in its own name', (tester) async {
    await _pumpApp(tester, const _OpensPicker());

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();

    for (final language in AppLanguage.values) {
      expect(
        find.descendant(
          of: find.byKey(E2eKeys.languageOption(language.code)),
          matching: find.text(language.nativeName),
        ),
        findsOneWidget,
        reason: language.code,
      );
    }
  });

  testWidgets('Arabic turns the running app right to left at once, and back', (
    tester,
  ) async {
    await _pumpApp(tester, const _OpensPicker());

    expect(_direction(tester, find.byType(_OpensPicker)), TextDirection.ltr);

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await _choose(tester, .ar);

    // The dialog is gone and the page under it is now right to left.
    expect(find.byKey(E2eKeys.languageOption('ar')), findsNothing);
    expect(_direction(tester, find.byType(_OpensPicker)), TextDirection.rtl);
    expect(
      Localizations.localeOf(tester.element(find.byType(_OpensPicker))),
      const Locale('ar'),
    );

    final prefs = await SharedPreferences.getInstance();

    expect(prefs.getString('app_language'), 'ar');

    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await _choose(tester, .en);

    expect(_direction(tester, find.byType(_OpensPicker)), TextDirection.ltr);
    expect(prefs.getString('app_language'), 'en');
  });

  testWidgets('the account menu opens the picker and names the current '
      'language', (tester) async {
    await _pumpApp(
      tester,
      const Align(alignment: .topRight, child: UserAccountButton()),
    );

    await tester.tap(find.byKey(E2eKeys.userAccountButton));
    await tester.pumpAndSettle();

    final entry = find.byKey(E2eKeys.userMenuLanguage);

    expect(entry, findsOneWidget);
    expect(
      find.descendant(of: entry, matching: find.textContaining('English')),
      findsOneWidget,
    );

    await tester.tap(entry);
    await tester.pumpAndSettle();
    await _choose(tester, .de);

    expect(activeAppLanguage, AppLanguage.de);
    expect(
      Localizations.localeOf(tester.element(find.byType(UserAccountButton))),
      const Locale('de'),
    );
  });

  testWidgets('Settings → Game carries the language and opens the picker', (
    tester,
  ) async {
    await _pumpApp(tester, const SingleChildScrollView(child: GameSection()));

    final setting = find.byKey(E2eKeys.settingsLanguage);

    expect(setting, findsOneWidget);
    expect(
      find.descendant(of: setting, matching: find.text('English')),
      findsOneWidget,
    );

    await tester.tap(setting);
    await tester.pumpAndSettle();
    await _choose(tester, .ja);

    expect(activeAppLanguage, AppLanguage.ja);
    expect(
      find.descendant(of: setting, matching: find.text('日本語')),
      findsOneWidget,
    );
  });
}
