import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/pulsing_dot.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/game/integration/widgets.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/anti_cheat_block.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/fair_play_block.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/faq_block.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/final_cta_block.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/footer_block.dart';
import 'package:playchess2earn/src/features/landing/presentation/blocks/public_nav_block.dart';
import 'package:playchess2earn/src/features/shell/integration/widgets.dart';
import 'package:url_launcher/link.dart';

import '../../support/pump_at.dart';

/// A landing band at the width the desktop layout branches assume.
///
/// The bands are taller than the window, so the scroll view the shared helper
/// does not supply has to come from here. Nothing in this file may call
/// `pumpAndSettle`: the page is allowed to hold a repeating animation, and a
/// settle would wait for it forever.
Future<void> _pump(
  WidgetTester tester,
  Widget child, {
  GoRouter? router,
}) async {
  await pumpAtWidth(
    tester,
    1400,
    SingleChildScrollView(child: child),
    // Unscaled: these assert what a block contains, and the landing's own
    // widths, rather than what a device of a given width gets.
    isScaled: false,
    height: 900,
    scope: (shell) => ProviderScope(
      overrides: [if (router != null) routerProvider.overrideWithValue(router)],
      child: shell,
    ),
  );
}

PublicNav _nav({VoidCallback? onStart, VoidCallback? onWatch}) =>
    PublicNav(onStart: onStart ?? () {}, onWatch: onWatch ?? () {});

void main() {
  testWidgets('the FAQ opens the first item by default and toggles on tap', (
    tester,
  ) async {
    await _pump(tester, const FaqBlock());

    // Anchored on a clause, not the whole answer: this is a test of the
    // accordion, and marketing gets to rewrite the prose without breaking it.
    final firstAnswer = find.textContaining('the result is decided by play');

    // The first item is open by default.
    expect(firstAnswer, findsOneWidget);

    // Tapping the open question collapses it. AnimatedSize swaps its child on
    // the first frame and animates only the box, so the answer is out of the
    // tree at once; the second pump just runs the 200ms box animation out.
    await tester.tap(find.textContaining('Is this legal?'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(firstAnswer, findsNothing);
  });

  testWidgets(
    'the public nav mirrors the app bar: brand logo + minimal Sign in',
    (tester) async {
      final router = GoRouter(
        routes: [GoRoute(path: '/', builder: (_, _) => _nav())],
      );

      await _pump(tester, _nav(), router: router);

      // Reuses the shell's brand mark and the auth feature's account action rather
      // than landing-local copies, so it can't drift from the standard app bar.
      expect(find.byType(MainLogo), findsOneWidget);
      expect(find.byType(UserAccountButton), findsOneWidget);
      // Signed out, it is the "Sign in" the e2e test starts from.
      expect(
        find.descendant(
          of: find.byKey(E2eKeys.signInEntry),
          matching: find.text('Sign in'),
        ),
        findsOneWidget,
      );

      // Same height as the shell's AppBar, via the shared token.
      final bar = tester.widget<SizedBox>(
        find
            .descendant(
              of: find.byType(PublicNav),
              matching: find.byType(SizedBox),
            )
            .first,
      );

      expect(bar.height, AppLayout.appBarHeight);
    },
  );

  testWidgets('the public nav must offer a live game and the way to start', (
    tester,
  ) async {
    var starts = 0;
    var watches = 0;

    final nav = _nav(onStart: () => starts++, onWatch: () => watches++);

    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => nav)],
    );

    await _pump(tester, nav, router: router);

    await tester.tap(find.text('Watch a live game'));
    await tester.tap(find.text('Start playing'));
    await tester.pump();

    expect(watches, 1);
    expect(starts, 1);
  });

  testWidgets('the public nav must fit every width from a phone up', (
    tester,
  ) async {
    final router = GoRouter(
      routes: [GoRoute(path: '/', builder: (_, _) => _nav())],
    );

    for (final width in const <double>[
      320,
      360,
      390,
      560,
      720,
      721,
      900,
      1400,
    ]) {
      await pumpAtWidth(
        tester,
        width,
        _nav(),
        height: 200,
        // Unscaled, so the breakpoint the assertion names is the window's.
        isScaled: false,
        scope: (shell) => ProviderScope(
          key: UniqueKey(),
          overrides: [routerProvider.overrideWithValue(router)],
          child: shell,
        ),
      );

      expect(tester.takeException(), isNull, reason: 'overflow at $width');

      // The way to start stays on every width; the live-game link is what a
      // phone gives up (mockup: `.lp-nav-watch` hidden at 720px).
      final start = find.text('Start playing');

      expect(start, findsOneWidget, reason: 'no Start playing at $width');
      expect(tester.getSize(start).width, greaterThan(0));
      expect(
        tester.getRect(start).right,
        lessThanOrEqualTo(tester.view.physicalSize.width),
        reason: 'Start playing off the screen at $width',
      );
      expect(
        find.text('Watch a live game'),
        width > 720 ? findsOneWidget : findsNothing,
        reason: 'live-game link at $width',
      );
    }
  });

  testWidgets('the fair-play note must lead to the fair-play policy', (
    tester,
  ) async {
    var reads = 0;

    await _pump(tester, FairPlayBlock(onReadPolicy: () => reads++));

    final link = find.text('Read the fair-play policy →');

    await tester.ensureVisible(link);
    await tester.tap(link);
    await tester.pump();

    expect(reads, 1);
  });

  testWidgets('each anti-cheat card names the layer it stands for', (
    tester,
  ) async {
    await _pump(tester, AntiCheatBlock(onSeeFairPlay: () {}));

    // The section head promises three layers; without these kickers the cards
    // never say which layer each one is.
    expect(find.text('AUTOMATIC CHECKS'), findsOneWidget);
    expect(find.text('COMMUNITY'), findsOneWidget);
    expect(find.text('REVIEW & APPEAL'), findsOneWidget);
  });

  testWidgets('every fair-play point carries its own glyph', (tester) async {
    await _pump(tester, FairPlayBlock(onReadPolicy: () {}));

    // One icon per point, not the same shield five times over.
    for (final icon in const [
      Icons.search,
      Icons.videocam_outlined,
      Icons.check_circle_outline,
      Icons.flag_outlined,
    ]) {
      expect(find.byIcon(icon), findsWidgets, reason: '$icon is missing');
    }
  });

  testWidgets('the game-review panel shows the position it screened', (
    tester,
  ) async {
    await _pump(tester, FairPlayBlock(onReadPolicy: () {}));

    // A verdict with no board is a claim; the board is the evidence.
    expect(find.byType(RawBoard), findsOneWidget);
  });

  testWidgets('the Verified Live tiles follow the switch', (tester) async {
    await _pump(tester, FairPlayBlock(onReadPolicy: () {}));

    // On by default: both sides are live.
    expect(find.text('LIVE'), findsNWidgets(2));

    await tester.tap(find.byType(MiniSwitch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));

    expect(find.text('LIVE'), findsNothing);
    expect(find.text('OFF'), findsNWidgets(2));
  });

  testWidgets('the live marker on the watch CTA is alive', (tester) async {
    await _pump(tester, FinalCtaBlock(onStart: () {}, onWatch: () {}));

    final dot = find.byType(PulsingDot);

    expect(dot, findsOneWidget);

    final before = tester
        .widget<FadeTransition>(
          find.descendant(of: dot, matching: find.byType(FadeTransition)),
        )
        .opacity
        .value;

    await tester.pump(const Duration(milliseconds: 300));

    final after = tester
        .widget<FadeTransition>(
          find.descendant(of: dot, matching: find.byType(FadeTransition)),
        )
        .opacity
        .value;

    // The opacity check is the part that catches someone quietly putting a
    // plain Container back.
    expect(after, isNot(before));
  });

  testWidgets('the footer says what the platform settles in', (tester) async {
    await _pump(tester, FooterBlock(onFollow: (_) {}));

    expect(find.text('USDT'), findsOneWidget);
    expect(find.text('USDC'), findsOneWidget);
  });

  testWidgets('the footer links our three social channels, each a new tab', (
    tester,
  ) async {
    await _pump(tester, FooterBlock(onFollow: (_) {}));

    final expected = {
      'Facebook': 'https://www.facebook.com/playinchess',
      'X': 'https://x.com/playinchess_com',
      'LinkedIn': 'https://www.linkedin.com/company/playinchess/',
    };

    for (final MapEntry(key: label, value: url) in expected.entries) {
      final link = tester.widget<Link>(
        find.ancestor(of: find.text(label), matching: find.byType(Link)),
      );

      expect(link.uri, Uri.parse(url), reason: label);
      expect(link.target, LinkTarget.blank, reason: label);
    }

    for (final label in ['Discord', 'Telegram', 'Twitch']) {
      expect(find.text(label), findsNothing, reason: label);
    }
  });

  testWidgets('only the footer entries with somewhere to go are live', (
    tester,
  ) async {
    final followed = <FooterDestination>[];

    await _pump(tester, FooterBlock(onFollow: followed.add));

    // Lobby and Create a game came alive once `/` stopped bouncing a guest
    // back here; the rest point where the lobby's own footer already does.
    const live = {
      'Lobby': FooterDestination.lobby,
      'Create a game': FooterDestination.createGame,
      'Watch live': FooterDestination.watchLive,
      'Tournaments': FooterDestination.tournaments,
      'Fair play': FooterDestination.fairPlay,
      'Puzzles': FooterDestination.puzzles,
      'Variants guide': FooterDestination.variantsGuide,
      'Careers': FooterDestination.careers,
      'Blog': FooterDestination.blog,
      'Contact': FooterDestination.contact,
      'Responsible play': FooterDestination.responsiblePlay,
      'AML / KYC': FooterDestination.amlKyc,
      'Licensing': FooterDestination.licensing,
      'Terms of service': FooterDestination.termsOfService,
      'Privacy policy': FooterDestination.privacyPolicy,
    };

    for (final label in live.keys) {
      await tester.tap(find.text(label));
    }

    await tester.pump();

    expect(followed, live.values);

    // "Over-the-board" has no page behind it, and the mockup's own link for it
    // is a preventDefault placeholder. Tapping it must do nothing rather than
    // pretend.
    await tester.tap(find.text('Over-the-board'));
    await tester.pump();

    expect(followed, live.values);
  });
}
