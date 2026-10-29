import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:money2/money2.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/brand_pawn.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_icons.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_scaffold.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

import '../../support/bundled_fonts.dart';

const _viewer = User(id: 7, email: 'zoe@example.com', nickname: 'zoe');

/// A three-figure balance with money in a game: the widest pill the header
/// is expected to carry on a phone.
const _staked = WalletBalance(
  availableUsd: 125.5,
  pendingUsd: 0,
  escrowUsd: 5,
  escrowStakeCount: 1,
  currency: 'USD',
);

/// Wider still: a four-figure balance with a two-figure stake locked.
const _rich = WalletBalance(
  availableUsd: 1250.5,
  pendingUsd: 0,
  escrowUsd: 25,
  escrowStakeCount: 1,
  currency: 'USD',
);

/// A session that is simply signed in, so the avatar (not "Sign in") is in
/// the row.
class _SignedIn extends AuthController {
  @override
  FutureOr<User?> build() => _viewer;
}

/// One game in progress against `magnus`, as the running-games stream would
/// report it.
final _running = GameState(
  id: 'g1',
  receivedAt: DateTime(2026),
  ownSide: .white,
  currentSide: .black,
  status: .inProgress,
  fen: 'rnbqkbnr/pppppppp/8/8/4P3/8/PPPP1PPP/RNBQKBNR b KQkq - 0 1',
  lobbyGame: Game.defaults().copyWith(
    id: 'g1',
    timeLimit: .limited,
    bet: Money.fromNum(10, isoCode: 'USDT'),
    whitePlayer: _viewer,
    blackPlayer: const User(id: 8, nickname: 'magnus', rating: 2800),
  ),
);

GoRouter _buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const MainScaffold(child: SizedBox.shrink()),
    ),
    GoRoute(
      path: '/welcome',
      builder: (_, _) => const Scaffold(body: Text('about-the-project')),
    ),
  ],
);

/// The logged-in shell at a real window width — scaled, as the app renders,
/// so a 390 phone lays the header out in 325 logical px.
Future<void> _pump(
  WidgetTester tester,
  double width, {
  WalletBalance balance = _staked,
  int unreadNotifications = 0,
  int unreadMessages = 0,
  List<GameState> running = const [],
}) async {
  tester.view.physicalSize = Size(width, 844);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _buildRouter();

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        routerProvider.overrideWithValue(router),
        currentUserProvider.overrideWith((ref) async => _viewer),
        authControllerProvider.overrideWith(_SignedIn.new),
        walletBalanceProvider.overrideWith((ref) async => balance),
        isRealMoneyAllowedProvider.overrideWithValue(true),
        unreadNotificationsCountProvider.overrideWith(
          (ref) async => unreadNotifications,
        ),
        unreadMessagesCountProvider.overrideWith((ref) async => unreadMessages),
        runningGamesProvider.overrideWith((ref) => Stream.value(running.lock)),
      ],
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

  // The wallet and the counts land a frame after the first settle.
  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

Future<void> _openDrawer(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.menu));
  await tester.pumpAndSettle();
}

/// The mark as drawn on screen, in window pixels — the rect follows every
/// transform above it, the app's own 1.2× scale included, so an untouched
/// mark measures `defaultSize × factor` and a squeezed one measures less.
double _pawnWidthOnScreen(WidgetTester tester) =>
    tester.getRect(find.byType(BrandPawn)).width;

const _fullPawn = BrandPawn.defaultSize * GlobalUiScale.factor;

void main() {
  // Real type, not the placeholder face: its digits run almost twice as wide
  // as Lato's, and a width budget measured in it fails a row that fits.
  setUpAll(loadBundledFonts);

  testWidgets(
    'a phone header carries the escrow badge without losing the mark',
    (tester) async {
      // The badge used to be dropped below a window-width rung, so a phone
      // player who could not cover a stake had no hint their money was in a
      // game. It is gated on escrow alone now, and the row makes room for it.
      await _pump(tester, 390);

      expect(tester.takeException(), isNull);
      expect(find.text('125.50'), findsOneWidget);
      expect(find.text('5.00'), findsOneWidget);
      expect(find.byIcon(Icons.lock_outline), findsOneWidget);

      // "Fits" has to mean the mark survives, not only that nothing threw: the
      // title is a `FittedBox(scaleDown)`, and the actions take their width
      // first, so an over-full row shrinks the pawn towards nothing silently
      // long before anything overflows.
      expect(
        _pawnWidthOnScreen(tester),
        moreOrLessEquals(_fullPawn, epsilon: 0.5),
      );
    },
  );

  testWidgets('a four-figure balance still fits a phone', (tester) async {
    // The budget is not tuned to one lucky number.
    await _pump(tester, 390, balance: _rich);

    expect(tester.takeException(), isNull);
    expect(find.text('1250.50'), findsOneWidget);
    expect(find.text('25.00'), findsOneWidget);
    expect(
      _pawnWidthOnScreen(tester),
      moreOrLessEquals(_fullPawn, epsilon: 0.5),
    );
  });

  testWidgets('on a phone the icon row lives in the drawer, not the bar', (
    tester,
  ) async {
    // Burger, mark, pill, three icons and the avatar do not fit in 325 logical
    // px whatever the paddings: the design's own phone pass slims the bar to
    // brand + balance + avatar, and the icon row's three destinations move
    // behind the burger — where two of them were already named.
    await _pump(tester, 390, running: [_running]);

    expect(find.byType(MainIcons), findsNothing);

    await _openDrawer(tester);

    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Messages'), findsOneWidget);
    expect(find.text('My games'), findsOneWidget);
    expect(find.byType(RunningGameTile), findsOneWidget);
    expect(find.text('magnus'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('the drawer carries the way to the landing too', (tester) async {
    // The bar's About moves behind the burger with the links, or a tablet and
    // a phone would have only the footer to find the landing by.
    await _pump(tester, 390);
    await _openDrawer(tester);

    await tester.tap(find.text('About'));
    await tester.pumpAndSettle();

    expect(find.text('about-the-project'), findsOneWidget);
  });

  testWidgets('no running games, no section in the drawer', (tester) async {
    await _pump(tester, 390);
    await _openDrawer(tester);

    expect(find.text('My games'), findsNothing);
    expect(find.byType(RunningGameTile), findsNothing);
  });

  testWidgets('the drawer carries the counts the bar no longer shows', (
    tester,
  ) async {
    // Folding the bell into the drawer must not hide what it was there to say.
    await _pump(tester, 390, unreadNotifications: 3, unreadMessages: 1);

    // The burger itself says there is something behind it.
    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isTrue);

    await _openDrawer(tester);

    expect(find.text('3'), findsOneWidget);
    expect(find.text('1'), findsOneWidget);
  });

  testWidgets('nothing unread, nothing on the burger', (tester) async {
    await _pump(tester, 390);

    expect(tester.widget<Badge>(find.byType(Badge)).isLabelVisible, isFalse);
  });

  testWidgets('the brand mark survives the narrowest phones (EG-240)', (
    tester,
  ) async {
    // The 28px overflow the ticket measured is long gone — folding the icon
    // row into the drawer and hiding the nickname paid for the 390 bench, and
    // the title's `FittedBox(scaleDown)` absorbs what is left instead of
    // striping over it. The shortage itself outlived that fix and merely
    // stopped looking like one: the compact bar's fixed cluster came to 287
    // logical px with a four-figure balance and a locked stake, so below a
    // real 376 the title slot held less than the mark's 26, and at 340 and
    // under it held nothing at all and the mark was scaled to a degenerate
    // zero. 320 is the floor a desktop browser will give you; 360 is the
    // commonest Android width there is.
    for (final width in [320.0, 360.0, 375.0]) {
      await _pump(tester, width, balance: _rich);

      expect(tester.takeException(), isNull, reason: 'at $width');
      expect(
        _pawnWidthOnScreen(tester),
        moreOrLessEquals(_fullPawn, epsilon: 0.5),
        reason: 'the mark is squeezed rather than drawn at $width',
      );
    }
  });

  testWidgets('a phone trades the pill\'s "+" for the brand mark', (
    tester,
  ) async {
    // A deviation, and named as one: the mockups carry `.bal-plus` at every
    // width and only tighten the pill around it. It buys the 32 logical px
    // the mark needs on a 320 phone, and it takes nothing out of reach —
    // the whole pill is one target and the popover behind it is where a
    // top-up actually happens, so the glyph was signposting an action that
    // is still exactly one tap away.
    await _pump(tester, 390, balance: _rich);

    expect(find.byIcon(Icons.add), findsNothing);

    // What the pill is *for* is all still on it.
    expect(find.text('1250.50'), findsOneWidget);
    expect(find.text('25.00'), findsOneWidget);
  });

  testWidgets('above the phone rung the "+" is back on the pill', (
    tester,
  ) async {
    await _pump(tester, 1000, balance: _rich);

    expect(find.byIcon(Icons.add), findsOneWidget);
  });

  testWidgets('the wordmark is full size the moment it appears', (
    tester,
  ) async {
    // `hasWordmark` fires just above `Breakpoints.tinyPhone` — 460 logical, a
    // real 552 — and the word wants 193 logical beside the mark. The slot was
    // 173, so the title arrived pre-shrunk: the rung turned the word on some
    // 40px before the bar had room for it, and a reader's first sight of the
    // brand was a scaled-down one.
    await _pump(tester, 560, balance: _rich);

    expect(find.text('PlayChess2Earn', findRichText: true), findsOneWidget);
    expect(
      _pawnWidthOnScreen(tester),
      moreOrLessEquals(_fullPawn, epsilon: 0.5),
    );
  });

  testWidgets('above the phone rung the icon row stays in the bar', (
    tester,
  ) async {
    // 1000 real px is 833 logical — the first tier without the tab bar.
    await _pump(tester, 1000, running: [_running]);

    expect(find.byType(MainIcons), findsOneWidget);
    expect(find.byIcon(Icons.lock_outline), findsOneWidget);
    expect(tester.takeException(), isNull);
    expect(
      _pawnWidthOnScreen(tester),
      moreOrLessEquals(_fullPawn, epsilon: 0.5),
    );

    // And the drawer does not double up what the bar already shows.
    await _openDrawer(tester);

    expect(find.byType(RunningGameTile), findsNothing);
  });
}
