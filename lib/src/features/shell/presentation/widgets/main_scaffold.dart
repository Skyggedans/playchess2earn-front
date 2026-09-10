import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/notifications/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_icons.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_logo.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_menu.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_tab_bar.dart';

class MainScaffold extends ConsumerWidget {
  const MainScaffold({
    super.key,
    required this.child,
    this.hasOwnBottomBar = false,
  });

  final Widget child;

  /// Whether the page pins a bottom bar of its own, so the shell must not stack
  /// the global one under it. See `RootShellRouteData.hasOwnBottomBar`.
  final bool hasOwnBottomBar;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final currentLocation = router.routerDelegate.currentConfiguration.uri.path;
    final authUser = ref.watch(currentUserProvider);
    final isLoggedIn = authUser.value != null;
    final width = MediaQuery.sizeOf(context).width;
    // At or below the desktop breakpoint the inline nav links collapse into a
    // burger that opens a drawer.
    //
    // The mockups disagree with each other about where: `design/styles.css:148`
    // hides the links at 760, `design/homepage.css:764` — the only rule that
    // actually surfaces a burger — says 980, and `design/notif.css:145` says
    // 1140. 1024 is the documented snap for that spread
    // (`Breakpoints.desktop`, "mockups: 1000 / 1024 / 1100"), and it is kept:
    // an iPad in landscape sits exactly on it and gets the drawer, which is the
    // right call for a touch device however the CSS files argue.
    final isCompact = width <= Breakpoints.desktop;
    // The bottom bar is the phone's navigation, as in the mockup. A tablet has
    // room for the drawer and would only lose content height to it.
    //
    // A page carrying its own bar declines this one rather than stacking two
    // identical strips of chrome, where no tap does what it looks like it does.
    // Same rung as the page's own check, so the two cannot disagree.
    final hasTabBar = width <= Breakpoints.phone && !hasOwnBottomBar;
    // The mark never leaves — only the word beside it, and only on the
    // smallest phones, which is where the mockup drops it too. It used to go
    // at 650, taking the mark with it and leaving the bar unbranded on every
    // phone and small tablet.
    final hasWordmark = width > Breakpoints.tinyPhone;

    return Scaffold(
      drawer: isCompact ? const _MainDrawer() : null,
      appBar: AppBar(
        backgroundColor: context.appColors.backgroundSwatch.shade500,
        // Compact windows expose the menu through a burger + drawer. Otherwise:
        // on the web the browser's own back control is enough, so we drop the
        // in-app button entirely — a null leading also frees the reserved
        // leading slot, keeping the logo flush-left. Desktop and mobile have no
        // such affordance, so they keep the back button on non-home routes.
        leading: isCompact
            ? const _MenuButton()
            : kIsWeb || currentLocation == '/'
            ? null
            : const _BackButton(),
        // AppBar gives its actions priority, so a tight window squeezes the
        // (min-width) title and it overflows — and Firefox renders the menu a
        // hair wider, tipping it over. Scaling the title down absorbs those few
        // pixels instead of overflowing.
        title: FittedBox(
          fit: .scaleDown,
          alignment: Alignment.centerLeft,
          child: Row(
            mainAxisSize: .min,
            spacing: 24,
            children: [
              MainLogo(hasWordmark: hasWordmark),
              if (!isCompact) const MainMenu(),
            ],
          ),
        ),
        // Taller than the default toolbar for more breathing room around the
        // nav / avatar, but short of the mockup's full 72px header. Shared with
        // the landing's public top bar via the token so the two stay in lockstep.
        toolbarHeight: AppLayout.appBarHeight,
        actions: [
          if (isLoggedIn) ...[
            // No balance where there is no money play — the pill's whole job is
            // to invite a top-up nobody in this region can make.
            if (ref.watch(isRealMoneyAllowedProvider)) const BalancePill(),
            const Spacer10(),
            // The icon row stays at every width, as the mockup keeps it — it
            // used to be dropped below 720, and notifications, messages and
            // running games were then reachable NOWHERE: not on the bottom bar,
            // not in the drawer. It only shrinks.
            MainIcons(isCompact: width <= Breakpoints.smallPhone),
            const Spacer10(),
          ],
          const UserAccountButton(),
          const Spacer10(),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            stops: const [0, 0.2],
            colors: [
              context.appColors.backgroundSwatch.shade500,
              context.appColors.backgroundSwatch.shade600,
            ],
          ),
        ),
        // The refund toast floats over whatever the player is doing, because
        // that is the only surface that reaches somebody who is simply playing
        // — the bell waits to be opened and the history card has to be gone
        // looking for. It renders nothing at all when there is no unread
        // refund, which is almost always.
        child: Stack(children: [child, const FairPlayRefundToast()]),
      ),
      bottomNavigationBar: hasTabBar
          ? MainTabBar(location: currentLocation)
          : null,
    );
  }
}

/// The compact-window burger that opens the navigation [_MainDrawer].
class _MenuButton extends StatelessWidget {
  const _MenuButton();

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) => IconButton(
        icon: const Icon(Icons.menu, size: 22),
        tooltip: MaterialLocalizations.of(context).openAppDrawerTooltip,
        onPressed: Scaffold.of(context).openDrawer,
      ),
    );
  }
}

/// The navigation drawer shown on compact windows — the main menu links that
/// otherwise sit inline in the app bar. A flat navy panel (no rounding, no tile
/// fills) with the wordmark left in place so it reads as the app bar's logo
/// showing through from underneath; the active link is just coloured text, like
/// the inline nav.
class _MainDrawer extends ConsumerWidget {
  const _MainDrawer();

  /// Left offset that lines the drawer wordmark up pixel-for-pixel with the app
  /// bar's logo. AppBar lays the title (the logo) out at `leadingWidth +
  /// titleSpacing`, and with the burger present those take their defaults —
  /// `kToolbarHeight` (56) and [NavigationToolbar.kMiddleSpacing] (16).
  static const double _logoLeadingInset =
      kToolbarHeight + NavigationToolbar.kMiddleSpacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final currentLocation = router.routerDelegate.currentConfiguration.uri.path;
    final menu = context.t.shell.mainMenu;

    void go(String location) {
      Navigator.of(context).pop();
      router.go(location);
    }

    return Drawer(
      // Match the app bar surface, drop the M3 tint and the rounded edge.
      backgroundColor: context.appColors.backgroundSwatch.shade500,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      child: SafeArea(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            const SizedBox(
              height: 56,
              child: Row(
                children: [
                  SizedBox(width: _logoLeadingInset),
                  MainLogo(),
                ],
              ),
            ),
            const SizedBox(height: 10),
            _DrawerLink(
              label: menu.play,
              isActive: currentLocation == '/',
              onTap: () => go('/'),
            ),
            _DrawerLink(
              label: menu.puzzles,
              isActive: currentLocation.startsWith('/puzzles'),
              onTap: () => go('/puzzles'),
            ),
            _DrawerLink(
              label: menu.players,
              isActive: currentLocation == '/players',
              onTap: () => go('/players'),
            ),
            _DrawerLink(
              label: menu.tournaments,
              isActive: currentLocation.startsWith('/tournament'),
              onTap: () => go(const TournamentsRoute().location),
            ),
            _DrawerLink(
              label: menu.watch,
              isActive: currentLocation == '/watch',
              onTap: () => go('/watch'),
            ),
            const SizedBox(height: 10),
            const Divider(height: 1),
            const SizedBox(height: 10),
            // Named, because a glyph with a badge is not a name and the drawer
            // is where somebody goes looking for one. Running games is not here:
            // it is a dropdown, not a page, and there is nowhere to send them.
            _DrawerLink(
              label: menu.notifications,
              isActive: currentLocation == '/notifications',
              onTap: () => go('/notifications'),
            ),
            _DrawerLink(
              label: menu.messages,
              isActive: currentLocation.startsWith('/messages'),
              onTap: () => go('/messages'),
            ),
          ],
        ),
      ),
    );
  }
}

class _DrawerLink extends StatelessWidget {
  const _DrawerLink({
    required this._label,
    required this._onTap,
    this._isActive = false,
  });

  final String _label;
  final VoidCallback _onTap;
  final bool _isActive;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Text(
          _label,
          style: context.textTheme.labelLarge?.copyWith(
            fontSize: 16,
            fontWeight: FontWeight.w700,
            color: _isActive ? context.colorScheme.primary : Palette.ink,
          ),
        ),
      ),
    );
  }
}

class _BackButton extends ConsumerWidget {
  const _BackButton();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);

    if (!router.canPop()) {
      return const SizedBox.shrink();
    }

    assert(debugCheckHasMaterialLocalizations(context));

    return IconButtonTheme(
      data: IconButtonThemeData(
        style: context.theme.iconButtonTheme.style!.copyWith(
          overlayColor: const WidgetStatePropertyAll(Colors.transparent),
          iconSize: const WidgetStatePropertyAll(16),
        ),
      ),
      child: IconButton(
        icon: const BackButtonIcon(),
        tooltip: MaterialLocalizations.of(context).backButtonTooltip,
        onPressed: () {
          if (kIsWeb) {
            navigateBack();
          } else {
            router.pop();
          }
        },
      ),
    );
  }
}
