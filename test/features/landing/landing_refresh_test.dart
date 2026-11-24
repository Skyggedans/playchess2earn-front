import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/app_language.dart';
import 'package:playchess2earn/src/core/i18n/app_language_settings.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/public_nav_block.dart';
import 'package:playchess2earn/src/features/landing/presentation/pages/landing_page.dart';
import 'package:playchess2earn/src/features/puzzles/integration/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/providers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../support/fake_support_chat.dart';

/// EG-816: the landing refreshed with what the site does today — the AI
/// coach, ten languages (and a picker a guest can reach), a door for
/// streamers, clubs and brands, an honest "building in public" band and a Beta
/// badge in the hero.
class _Guest extends AuthController {
  @override
  FutureOr<User?> build() => null;
}

GoRouter _buildRouter() => GoRouter(
  initialLocation: '/welcome',
  routes: [
    GoRoute(
      path: '/welcome',
      builder: (_, _) =>
          const Material(type: .transparency, child: LandingPage()),
    ),
    for (final path in const [
      '/',
      '/signup',
      '/sponsors',
      '/tournaments',
      '/watch',
      '/puzzles',
    ])
      GoRoute(
        path: path,
        builder: (_, state) => Scaffold(body: Text('page ${state.uri.path}')),
      ),
  ],
);

/// The whole landing for a guest at a window [width], scaled as the app is.
/// Nothing here may settle: the page holds repeating animations.
Future<GoRouter> _pump(
  WidgetTester tester, {
  double width = 1440,
  Locale? locale,
}) async {
  tester.view.physicalSize = Size(width, 1000);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _buildRouter();

  addTearDown(router.dispose);

  await tester.pumpWidget(
    ProviderScope(
      key: UniqueKey(),
      retry: (_, _) => null,
      overrides: [
        routerProvider.overrideWithValue(router),
        supportChatBridgeProvider.overrideWithValue(FakeSupportChat()),
        currentUserProvider.overrideWith((ref) async => null),
        authControllerProvider.overrideWith(_Guest.new),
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
          locale: locale,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLanguage.supportedLocales,
          builder: (context, shell) => GlobalUiScale(child: shell!),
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

String _path(GoRouter router) =>
    router.routerDelegate.currentConfiguration.uri.path;

/// The section heads, top to bottom, as the page draws their eyebrows.
const _sectionOrder = [
  'HOW WE FIGHT CHEATING',
  'HOW IT WORKS',
  'WHY PLAY HERE',
  'AI COACH',
  'FAIR PLAY & ANTI-CHEAT',
  'WAYS TO PLAY',
  'TRY IT RIGHT HERE',
  'FOR STREAMERS, CLUBS & BRANDS',
  'QUESTIONS',
  'BUILDING IN PUBLIC',
  'OUR MISSION',
];

/// The AI coach's eyebrow as `landing_ar.i18n.json` has it.
const _arabicAiCoach = 'مدرب الذكاء الاصطناعي';

void main() {
  // Every translated language is a deferred library that only loads on the
  // real event loop, so they are loaded once up front.
  setUpAll(LocaleSettings.instance.loadAllLocales);

  setUp(() => SharedPreferences.setMockInitialValues({}));

  tearDown(() async {
    await applyAppLanguage(.en);
  });

  testWidgets('the new sections sit in the page in their order', (
    tester,
  ) async {
    await _pump(tester);

    final tops = _sectionOrder.map((eyebrow) {
      final head = find.text(eyebrow);

      expect(head, findsOneWidget, reason: '$eyebrow is missing');

      return tester.getTopLeft(head).dy;
    }).toList();

    for (final (index, top) in tops.indexed.skip(1)) {
      expect(
        top,
        greaterThan(tops[index - 1]),
        reason: '${_sectionOrder[index]} is above ${_sectionOrder[index - 1]}',
      );
    }
  });

  testWidgets('the hero says the site is in beta with registration open', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('BETA'), findsOneWidget);
    expect(find.text('Registration is open'), findsOneWidget);
    expect(find.textContaining('closed beta'), findsNothing);
  });

  testWidgets('the AI coach is shown with a board, a flagged move and the '
      "coach's answer, and asks nothing of the server", (tester) async {
    await _pump(tester);

    expect(find.text('Blunder. Kxd7 was best.'), findsOneWidget);
    expect(find.textContaining('Kxd7 takes the loose knight'), findsOneWidget);

    // The flagged move is shown with the board it was played on.
    final review = find.ancestor(
      of: find.text('Blunder. Kxd7 was best.'),
      matching: find.byType(SurfaceCard),
    );

    expect(
      find.descendant(of: review.first, matching: find.byType(RawBoard)),
      findsOneWidget,
    );
  });

  testWidgets('the AI coach sends a guest to sign up', (tester) async {
    final router = await _pump(tester);

    await _tap(tester, find.text('Play a game to get your review'));

    expect(_path(router), '/signup');
  });

  testWidgets('all ten languages are named, each in its own name', (
    tester,
  ) async {
    await _pump(tester);

    for (final language in AppLanguage.values) {
      expect(
        find.text(language.nativeName),
        findsOneWidget,
        reason: language.code,
      );
    }
  });

  testWidgets('streamers, clubs and brands are sent to the sponsors page', (
    tester,
  ) async {
    final router = await _pump(tester);

    await _tap(tester, find.text('Partner with us'));

    expect(_path(router), '/sponsors');
  });

  testWidgets('streamers and clubs are sent to the tournaments', (
    tester,
  ) async {
    final router = await _pump(tester);

    await _tap(tester, find.text('Browse tournaments'));

    expect(_path(router), '/tournaments');
  });

  testWidgets('watching a live game from the public nav leads to the Watch '
      'hub', (tester) async {
    final router = await _pump(tester);

    await _tap(
      tester,
      find.descendant(
        of: find.byType(PublicNav),
        matching: find.text('Watch a live game'),
      ),
    );

    expect(_path(router), '/watch');
  });

  testWidgets('building in public says what works today and what is next', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text('Live games in 9 chess variants'), findsOneWidget);
    expect(find.text('AI review of every finished game'), findsOneWidget);
    expect(find.text('Mobile apps for iOS and Android'), findsOneWidget);
  });

  test('the new copy says skill decides, never skill pays or a bet', () {
    final landing =
        jsonDecode(
              File(
                'lib/src/features/landing/i18n/landing_en.i18n.json',
              ).readAsStringSync(),
            )
            as Map<String, Object?>;

    // Every word the new sections say, read off the source strings.
    final words = [
      'aiCoach',
      'creators',
      'building',
    ].map((section) => jsonEncode(landing[section])).join(' ').toLowerCase();

    expect(landing['creators'], isNotNull);
    expect(words, contains('skill decides'));

    // Building in public speaks of features, never of internal figures.
    final building = jsonEncode(landing['building']).toLowerCase();

    for (final internal in const ['%', 'mockup', 'domain']) {
      expect(building, isNot(contains(internal)), reason: internal);
    }

    for (final banned in const [
      'jackpot',
      'win big',
      'bet',
      'bets',
      'wager',
      'get paid',
      'skill pays',
    ]) {
      expect(words, isNot(contains(RegExp('\\b$banned\\b'))), reason: banned);
    }
  });

  testWidgets('a guest switches the language from the public nav', (
    tester,
  ) async {
    await _pump(tester);

    final picker = find.descendant(
      of: find.byType(PublicNav),
      matching: find.byTooltip('Language'),
    );

    expect(picker, findsOneWidget);

    await _tap(tester, picker);
    await tester.pump(const Duration(milliseconds: 300));

    await tester.tap(find.byKey(E2eKeys.languageOption('de')));
    await tester.pump(const Duration(milliseconds: 300));

    expect(activeAppLanguage, AppLanguage.de);
    expect(find.text('Jetzt spielen'), findsWidgets);
    expect(find.text('Start playing'), findsNothing);
  });

  for (final width in const <double>[1440, 1140, 390]) {
    testWidgets('the landing lays out without overflow at $width', (
      tester,
    ) async {
      await _pump(tester, width: width);

      expect(tester.takeException(), isNull);

      final view = tester.view.physicalSize.width;

      for (final eyebrow in const [
        'AI COACH',
        'FOR STREAMERS, CLUBS & BRANDS',
        'BUILDING IN PUBLIC',
      ]) {
        final rect = tester.getRect(find.text(eyebrow));

        expect(rect.width, greaterThan(0), reason: eyebrow);
        expect(rect.right, lessThanOrEqualTo(view), reason: eyebrow);
      }
    });
  }

  for (final width in const <double>[1440, 390]) {
    testWidgets('the landing reads right to left in Arabic at $width', (
      tester,
    ) async {
      // Off the fake clock: the language's plural rules and strings load
      // asynchronously, and a widget test's clock never lets them land.
      await tester.runAsync(() => applyAppLanguage(.ar));
      await _pump(tester, width: width, locale: const Locale('ar'));

      expect(tester.takeException(), isNull);
      expect(
        Directionality.of(tester.element(find.byType(LandingPage))),
        TextDirection.rtl,
      );
      // The new sections read in Arabic, not English left behind.
      expect(find.text('AI COACH'), findsNothing);
      expect(find.text(_arabicAiCoach), findsOneWidget);
    });
  }
}
