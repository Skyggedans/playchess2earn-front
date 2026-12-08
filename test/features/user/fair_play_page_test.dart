import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/core/widgets/page_content.dart';
import 'package:playchess2earn/src/core/widgets/pf_card.dart';
import 'package:playchess2earn/src/features/user/domain/fair_play_video.dart';
import 'package:playchess2earn/src/features/user/presentation/pages/fair_play_page.dart';
import 'package:playchess2earn/src/features/user/presentation/profile/widgets/due_process_card.dart';
import 'package:playchess2earn/src/features/user/presentation/widgets/fair_play_video_frame.dart';

/// A real router, because the page's one link is a route: `/fair-play` shows
/// the page, and the profile tab it leads to is a marker.
GoRouter _buildRouter() => GoRouter(
  initialLocation: '/fair-play',
  routes: [
    GoRoute(
      path: '/fair-play',
      builder: (_, _) => const Scaffold(body: FairPlayPage()),
    ),
    GoRoute(
      path: '/settings/:section',
      builder: (_, state) =>
          Scaffold(body: Text('settings-${state.pathParameters['section']}')),
    ),
    GoRoute(
      path: '/@me/:tab',
      builder: (_, state) =>
          Scaffold(body: Text('profile-${state.pathParameters['tab']}')),
    ),
  ],
);

Future<GoRouter> _pump(WidgetTester tester, {double width = 1440}) async {
  tester.view.physicalSize = Size(width, 2400);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _buildRouter();

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      child: TranslationProvider(
        child: MaterialApp.router(
          theme: darkTheme,
          localizationsDelegates: GlobalMaterialLocalizations.delegates,
          supportedLocales: AppLocaleUtils.supportedLocales,
          builder: (context, shell) => GlobalUiScale(child: shell),
          routerConfig: router,
        ),
      ),
    ),
  );

  await tester.pumpAndSettle();

  return router;
}

/// [finder] inside the page's own column — the site footer below it repeats
/// some of the page's names as links (EG-839).
Finder _inPage(Finder finder) =>
    find.descendant(of: find.byType(PageContent), matching: finder);

void main() {
  final t = AppLocale.en.buildSync().user.fairPlayPage;
  final due = AppLocale.en.buildSync().user.profile.reputation;

  testWidgets('says what the server does on a puzzle session', (tester) async {
    await _pump(tester);

    expect(_inPage(find.text(t.title)), findsOneWidget);
    expect(find.text(t.lede), findsOneWidget);
    expect(find.text(t.server.title), findsOneWidget);
    expect(find.text(t.server.moves), findsOneWidget);
    expect(find.text(t.server.solution), findsOneWidget);
    expect(find.text(t.server.checks), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('and claims nothing the puzzle server does not do', (
    tester,
  ) async {
    // There is no device check on any session, and a puzzle session opens no
    // case: an illegal move is a 400, a replay finds an advanced ply, time is
    // read from the server's own clock. The copy is held to exactly that.
    await _pump(tester);

    expect(find.textContaining('device check'), findsNothing);
    expect(find.textContaining('opens a case'), findsNothing);
    expect(t.server.checks, contains('server clock'));
    expect(t.server.moves, contains('rejected'));
  });

  testWidgets('scopes cases and refunds to staked chess games', (tester) async {
    // The due-process steps and the refund are the chess game's machinery. A
    // puzzle player arriving from the hub's banner must read them as such,
    // not as a promise about their run.
    await _pump(tester);

    final heading = find.text(t.chess.heading);

    expect(heading, findsOneWidget);
    expect(find.text(t.chess.note), findsOneWidget);
    expect(t.chess.heading, contains('chess'));
    expect(t.refund.title, contains('chess'));
    expect(t.refund.body, contains('staked chess game'));
    // The heading stands between the puzzle card and the chess cards.
    expect(
      tester.getTopLeft(heading).dy,
      greaterThan(tester.getBottomLeft(find.text(t.server.checks)).dy),
    );
    expect(
      tester.getTopLeft(heading).dy,
      lessThan(tester.getTopLeft(find.byType(DueProcessCard)).dy),
    );
  });

  testWidgets('tells how a case is decided with the shared due-process card', (
    tester,
  ) async {
    // The steps are the Reputation tab's, verbatim: one description of the
    // process for the whole app, or the two would drift apart.
    await _pump(tester);

    expect(find.byType(DueProcessCard), findsOneWidget);
    expect(find.text(due.dueTitle), findsOneWidget);
    expect(find.text(due.due1), findsOneWidget);
    expect(find.text(due.due4), findsOneWidget);
  });

  testWidgets('describes the refund as following a verdict, not a flag', (
    tester,
  ) async {
    await _pump(tester);

    expect(find.text(t.refund.title), findsOneWidget);
    expect(find.text(t.refund.body), findsOneWidget);
    expect(find.text(t.refund.later), findsOneWidget);
    // The mockup's "caught cheating = instant full refund" is a promise no
    // system keeps; the page must not make it either.
    expect(find.textContaining('instant'), findsNothing);
  });

  testWidgets('the due-process card leads to the Tribunal tab', (tester) async {
    final router = await _pump(tester);

    await tester.ensureVisible(find.text(t.tribunal.cta));
    await tester.tap(find.text(t.tribunal.cta));
    await tester.pumpAndSettle();

    expect(
      router.routerDelegate.currentConfiguration.uri.path,
      '/@me/tribunal',
    );
    expect(find.text('profile-tribunal'), findsOneWidget);
  });

  testWidgets('fits a 390 phone without overflowing', (tester) async {
    await _pump(tester, width: 390);

    expect(_inPage(find.text(t.title)), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  group('the explainer video (EG-887)', () {
    for (final width in [375.0, 1440.0]) {
      testWidgets('sits under the intro and above the first card, as wide as '
          'the cards, at $width', (tester) async {
        await _pump(tester, width: width);

        final poster = find.byKey(E2eKeys.fairPlayVideoPoster);
        final firstCard = find.ancestor(
          of: find.text(t.why.title),
          matching: find.byType(PfCard),
        );

        expect(poster, findsOneWidget);
        expect(find.text(FairPlayVideo.title), findsOneWidget);
        expect(find.byType(FairPlayVideoFrame), findsNothing);
        expect(find.byType(HtmlElementView), findsNothing);
        expect(find.byType(PlatformViewLink), findsNothing);
        expect(
          tester.getTopLeft(poster).dy,
          greaterThan(tester.getBottomLeft(find.text(t.lede)).dy),
        );
        expect(
          tester.getBottomLeft(find.text(FairPlayVideo.title)).dy,
          lessThan(tester.getTopLeft(firstCard).dy),
        );

        final posterSize = tester.getSize(poster);

        expect(posterSize.width, tester.getSize(firstCard).width);
        expect(posterSize.height, closeTo(posterSize.width * 9 / 16, 0.5));
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('the paid-mode checks (EG-825)', () {
    testWidgets('says why, what free play gets and what paid modes collect', (
      tester,
    ) async {
      await _pump(tester);

      for (final text in [
        t.why.title,
        t.why.body,
        t.free.title,
        t.free.body,
        t.paid.title,
        t.paid.lede,
        t.paid.focus,
        t.paid.pointer,
        t.paid.automation,
        t.paid.timing,
        t.paid.never,
        t.use.title,
        t.use.signals,
        t.use.people,
        t.payouts.title,
        t.payouts.body,
        t.keep.title,
        t.keep.body,
        t.choice.title,
        t.choice.paidOnly,
        t.choice.withdraw,
        t.choice.rules,
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }

      expect(tester.takeException(), isNull);
    });

    testWidgets('the choice leads to Settings → Privacy, where consent is '
        'withdrawn', (tester) async {
      final router = await _pump(tester);

      await tester.ensureVisible(find.text(t.choice.cta));
      await tester.tap(find.text(t.choice.cta));
      await tester.pumpAndSettle();

      expect(
        router.routerDelegate.currentConfiguration.uri.path,
        '/settings/privacy',
      );
    });

    test('claims nothing version 1 does not do: no camera, microphone, '
        'screen, video or arena', () {
      // Those come with version 2 (EG-820); every claim here has a service
      // behind it, and none of those has one yet.
      final copy = [
        t.lede,
        t.why.body,
        t.free.body,
        t.paid.lede,
        t.paid.focus,
        t.paid.pointer,
        t.paid.automation,
        t.paid.timing,
        t.paid.never,
        t.use.signals,
        t.use.people,
        t.payouts.body,
        t.keep.body,
        t.choice.paidOnly,
        t.choice.withdraw,
        t.choice.rules,
        t.chess.note,
      ].join(' ').toLowerCase();

      for (final word in [
        'camera',
        'microphone',
        'screen',
        'video',
        'arena',
        'phone',
      ]) {
        expect(copy, isNot(contains(word)), reason: word);
      }
    });

    test('no longer says a puzzle session never goes to a case', () {
      // A paid puzzle payout refused after review opens a Tribunal case now
      // (EG-824).
      expect(t.chess.note, isNot(contains('no case')));
      expect(t.payouts.body, contains('Tribunal'));
    });
  });
}
