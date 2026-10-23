import 'dart:async';

import 'package:fast_immutable_collections/fast_immutable_collections.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:hooks_riverpod/hooks_riverpod.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/core/theme/dark_theme.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/auth/presentation/widgets/user_account_button.dart';
import 'package:playchess2earn/src/features/game/domain/entities/game_state.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/messages/application/messages_provider.dart';
import 'package:playchess2earn/src/features/notifications/application/providers.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/brand_pawn.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_menu.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_scaffold.dart';
import 'package:playchess2earn/src/features/user/domain/entities/user.dart';
import 'package:playchess2earn/src/features/wallet/application/wallet_provider.dart';
import 'package:playchess2earn/src/features/wallet/domain/entities/wallet.dart';

import '../../support/bundled_fonts.dart';

const _viewer = User(id: 7, email: 'zoe@example.com', nickname: 'zoe');

/// The project's long-name bench, as `account_button_width_test` uses it.
const _longNamed = User(
  id: 8,
  email: 'gm@example.com',
  nickname: 'grandmaster_magnus99',
);

/// The widest pill the bar carries: a four-figure balance with a stake locked.
const _rich = WalletBalance(
  availableUsd: 1250.5,
  pendingUsd: 0,
  escrowUsd: 25,
  escrowStakeCount: 1,
  currency: 'USD',
);

/// Browser windows the bar has to hold, in real pixels — every common laptop
/// and desktop width from the narrowest one that still gets a desktop layout.
/// `GlobalUiScale` lays the app out in `window / 1.2`, so these reach the
/// layout as 1025 … 1600 logical pixels.
const _desktopWindows = [
  1230.0,
  1280.0,
  1366.0,
  1440.0,
  1536.0,
  1600.0,
  1920.0,
];

class _SignedIn extends AuthController {
  _SignedIn(this._user);

  final User _user;

  @override
  FutureOr<User?> build() => _user;
}

GoRouter _buildRouter() => GoRouter(
  routes: [
    GoRoute(
      path: '/',
      builder: (_, _) => const MainScaffold(child: SizedBox.shrink()),
    ),
  ],
);

/// The signed-in shell at a real window width — scaled, as the app renders.
Future<void> _pump(
  WidgetTester tester,
  double width, {
  User user = _viewer,
}) async {
  tester.view.physicalSize = Size(width, 900);
  tester.view.devicePixelRatio = 1;

  addTearDown(tester.view.reset);

  final router = _buildRouter();

  await tester.pumpWidget(
    ProviderScope(
      retry: (_, _) => null,
      overrides: [
        routerProvider.overrideWithValue(router),
        currentUserProvider.overrideWith((ref) async => user),
        authControllerProvider.overrideWith(() => _SignedIn(user)),
        walletBalanceProvider.overrideWith((ref) async => _rich),
        isRealMoneyAllowedProvider.overrideWithValue(true),
        unreadNotificationsCountProvider.overrideWith((ref) async => 2),
        unreadMessagesCountProvider.overrideWith((ref) async => 1),
        runningGamesProvider.overrideWith(
          (ref) => Stream.value(const <GameState>[].lock),
        ),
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

  await tester.pump(const Duration(milliseconds: 100));
  await tester.pump();
}

/// The mark as drawn, in window pixels: the rect follows every transform above
/// it, so a title the `FittedBox` has scaled measures less than the full mark.
double _pawn(WidgetTester tester) =>
    tester.getRect(find.byType(BrandPawn)).width;

const _fullPawn = BrandPawn.defaultSize * GlobalUiScale.factor;

/// The account button in the app's own logical pixels.
double _accountWidth(WidgetTester tester) =>
    tester.getRect(find.byType(UserAccountButton)).width / GlobalUiScale.factor;

void main() {
  // Real type: the width budget below is measured in it, and the placeholder
  // face lays the nav labels out narrower than the app ever will.
  setUpAll(loadBundledFonts);

  testWidgets('the brand is never scaled to pay for the inline nav', (
    tester,
  ) async {
    // The ticket's overflow was absorbed by the title's `FittedBox(scaleDown)`
    // — which cured the striping and kept the cause: the bar asks for more
    // width than it has, and `AppBar` serves its actions first, so the title
    // simply shrinks. At the old rung the brand and all five nav labels were
    // drawn at 0.799 of their size, and only reached full size at a real 1416.
    for (final window in _desktopWindows) {
      await _pump(tester, window);

      expect(tester.takeException(), isNull, reason: 'at $window');
      expect(
        _pawn(tester),
        moreOrLessEquals(_fullPawn, epsilon: 0.5),
        reason: 'the title is scaled down at a $window window',
      );
    }
  });

  testWidgets('a nickname cannot shrink the brand (EG-91)', (tester) async {
    // The bar's width was partly the player's to set: the nickname beside the
    // avatar is unbounded, so a 20-character one pushed the shortfall up to a
    // real 1552 — every laptop made — and squeezed the mark to 0.833 even at
    // the width where the nav otherwise fits.
    for (final window in _desktopWindows) {
      await _pump(tester, window, user: _longNamed);

      expect(tester.takeException(), isNull, reason: 'at $window');
      expect(
        _pawn(tester),
        moreOrLessEquals(_fullPawn, epsilon: 0.5),
        reason: 'a long nickname shrinks the title at a $window window',
      );
    }
  });

  testWidgets('a tablet does not pay for a nickname either', (tester) async {
    // The same unbounded name, one tier down: with the links already behind
    // the burger the mark was still being scaled to 0.489 at a real 865,
    // because the name slot grew past what the compact bar had left over.
    for (final window in [865.0, 920.0, 1000.0, 1100.0, 1229.0]) {
      await _pump(tester, window, user: _longNamed);

      expect(tester.takeException(), isNull, reason: 'at $window');
      expect(
        _pawn(tester),
        moreOrLessEquals(_fullPawn, epsilon: 0.5),
        reason: 'a long nickname shrinks the title at a $window window',
      );
    }
  });

  testWidgets('a long nickname gives way instead of the bar', (tester) async {
    // What the bar spends on a name is the design's to decide, not the
    // player's: the slot holds the 12-character bench whole and ellipsises
    // anything longer, which is 172 logical px of avatar, name and chrome.
    await _pump(tester, 1920, user: _longNamed);

    expect(_accountWidth(tester), lessThanOrEqualTo(172.5));
  });

  testWidgets('the inline nav waits for the width that fits it', (
    tester,
  ) async {
    // A real 1230 is 1025 logical — one pixel above the old rung. The full bar
    // (brand 200, nav 452, pill 180, icons 144, avatar 44, spacings 62) wants
    // 1106 logical before a nickname, so the links cannot be inline here.
    await _pump(tester, 1230);

    expect(find.byType(MainMenu), findsNothing);
    expect(find.byIcon(Icons.menu), findsOneWidget);
  });

  testWidgets('a wide desktop keeps the links in the bar', (tester) async {
    // A real 1536 is 1280 logical, where the whole bar fits at full size.
    await _pump(tester, 1536);

    expect(find.byType(MainMenu), findsOneWidget);
    expect(find.byIcon(Icons.menu), findsNothing);
  });

  testWidgets('the drawer carries the links the bar cannot show', (
    tester,
  ) async {
    // Moving the rung up must not strand the destinations: below it they are
    // where every compact window already keeps them.
    await _pump(tester, 1230);

    await tester.tap(find.byIcon(Icons.menu));
    await tester.pumpAndSettle();

    expect(find.text('Tournaments'), findsOneWidget);
    expect(find.text('Puzzles'), findsOneWidget);
  });
}
