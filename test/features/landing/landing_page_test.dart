import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/footer_block.dart';
import 'package:playchess2earn/src/features/landing/presentation/pages/landing_page.dart';
import 'package:playchess2earn/src/features/puzzles/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';

import '../../support/fake_support_chat.dart';

const _member = User(id: 7, nickname: 'winged004');

late FakeSupportChat _chat;

class _Session extends AuthController {
  _Session(this._user);

  final User? _user;

  @override
  FutureOr<User?> build() => _user;
}

/// Every destination the landing can send somebody to, each a page that names
/// itself.
GoRouter _buildRouter() => GoRouter(
  initialLocation: '/welcome',
  routes: [
    // Full-bleed, as the shell renders it: no scaffold, but a transparent
    // Material underneath, which the page's switches need.
    GoRoute(
      path: '/welcome',
      builder: (_, _) =>
          const Material(type: .transparency, child: LandingPage()),
    ),
    for (final path in const [
      '/',
      '/signup',
      '/puzzles',
      '/eligible-jurisdictions',
      '/terms',
      '/privacy',
      '/contact',
      '/settings/:section',
      '/tournaments',
      '/watch',
    ])
      GoRoute(
        path: path,
        builder: (_, state) => Scaffold(body: Text('page ${state.uri.path}')),
      ),
  ],
);

/// The whole landing, as [user] sees it. Nothing here may settle: the page
/// holds repeating animations, and a settle would wait for them forever.
Future<GoRouter> _pump(WidgetTester tester, {User? user}) async {
  tester.view.physicalSize = const Size(1400, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _buildRouter();

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        routerProvider.overrideWithValue(router),
        supportChatBridgeProvider.overrideWithValue(_chat),
        currentUserProvider.overrideWith((ref) async => user),
        authControllerProvider.overrideWith(() => _Session(user)),
        liveGamesProvider.overrideWith(
          (ref) => Stream.value(const IListConst<GameState>([])),
        ),
        puzzleDemoProvider.overrideWith(
          (ref) => Completer<PuzzleDemo>().future,
        ),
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

  return router;
}

Future<void> _tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder.first);
  await tester.pump();

  await tester.tap(finder.first);
  await tester.pump(const Duration(milliseconds: 100));
}

Finder _footer(String label) =>
    find.descendant(of: find.byType(FooterBlock), matching: find.text(label));

void main() {
  final start = t.landing.hero.ctaStart;

  // Every translated language is a deferred library that only loads on the
  // real event loop, so they are loaded once up front.
  setUpAll(LocaleSettings.instance.loadAllLocales);

  setUp(() => _chat = FakeSupportChat());

  tearDown(() async {
    await applyAppLanguage(.en);
  });

  testWidgets('a guest starting from the landing signs up', (tester) async {
    final router = await _pump(tester);

    await _tap(tester, find.text(start));

    expect(router.routerDelegate.currentConfiguration.uri.path, '/signup');
  });

  testWidgets('a member starting from the landing goes to the lobby', (
    tester,
  ) async {
    // The landing is open to members now — it is the "about" page — and a
    // member already has the account the sign-up form would make.
    final router = await _pump(tester, user: _member);

    await _tap(tester, find.text(start));

    expect(router.routerDelegate.currentConfiguration.uri.path, '/');
  });

  const destinations = {
    'Lobby': '/',
    'Create a game': '/',
    'Puzzles': '/puzzles',
    'Responsible play': '/settings/responsible-play',
    'AML / KYC': '/settings/verification',
    'Licensing': '/eligible-jurisdictions',
    'Terms of service': '/terms',
    'Privacy policy': '/privacy',
  };

  for (final MapEntry(key: label, value: path) in destinations.entries) {
    testWidgets('the footer\'s $label leads to $path', (tester) async {
      final router = await _pump(tester);

      await _tap(tester, _footer(label));

      expect(router.routerDelegate.currentConfiguration.uri.path, path);
    });
  }

  testWidgets("the footer's Contact leads to the contact page, not straight "
      'into the chat', (tester) async {
    final router = await _pump(tester);

    await _tap(tester, _footer('Contact'));

    expect(router.routerDelegate.currentConfiguration.uri.path, '/contact');
    expect(_chat.opened, isEmpty);
  });

  // The footer used to route by the English label, so in every other language
  // the whole footer — the legal pages included — rendered as dead text.
  const translated = {
    'Условия использования': '/terms',
    'Политика конфиденциальности': '/privacy',
    'Ответственная игра': '/settings/responsible-play',
    'Лицензирование': '/eligible-jurisdictions',
    'Лобби': '/',
    'Задачи': '/puzzles',
  };

  for (final MapEntry(key: label, value: path) in translated.entries) {
    testWidgets('in Russian the footer\'s $label leads to $path', (
      tester,
    ) async {
      await tester.runAsync(() => applyAppLanguage(.ru));

      final router = await _pump(tester);

      await _tap(tester, _footer(label));

      expect(router.routerDelegate.currentConfiguration.uri.path, path);
    });
  }

  testWidgets("in Arabic the footer's terms of service lead to /terms", (
    tester,
  ) async {
    await tester.runAsync(() => applyAppLanguage(.ar));

    final router = await _pump(tester);

    await _tap(tester, _footer('شروط الخدمة'));

    expect(router.routerDelegate.currentConfiguration.uri.path, '/terms');
  });
}
