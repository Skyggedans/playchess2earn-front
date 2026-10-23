import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/messages/integration/providers.dart';
import 'package:playchess2earn/src/features/notifications/integration/providers.dart';
import 'package:playchess2earn/src/features/notifications/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_icons.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_logo.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_menu.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_tab_bar.dart';

/// The app bar's leading slot on a compact window, where the burger sits in
/// it. Tighter than AppBar's default [kToolbarHeight]: the slot is centred on
/// a 22 logical px glyph, so 56 pushed the mark 17 px clear of it against the
/// mockup's 12, and 44 lands at 11 — the mockup's gap, and 12 logical px of
/// the title's own width handed back. The tap target is still 44 logical, a
/// real 53, comfortably over the 48 Material asks for.
const double _compactLeadingWidth = 44;

/// The app bar's title spacing on a compact window. Zero, because
/// [_compactLeadingWidth] already spends 11 logical px on the gap from the
/// burger glyph to the mark and the mockup wants 12 there, not 23: the
/// default 16 on each side of the title, and even the 4 this held while the
/// slot was 56, were width a phone's header does not have (EG-240). Shared
/// with the drawer, which lines its wordmark up with the bar's.
const double _compactTitleSpacing = 0;

/// Gap between the app bar's actions: 10 on a wide window, the mockup's
/// phone-tier 8 (`homepage.css` ≤560: `.nav-right { gap: 8px }`) on a compact
/// one.
const double _wideActionGap = 10;
const double _compactActionGap = 8;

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
    // The icon row — notifications, messages, running games — stays in the bar
    // down to the phone rung and then folds into the drawer. Measured, not
    // guessed: a 390 phone lays the header out in 325 logical px, and a
    // burger, the mark, the balance pill, three icons and the avatar come to
    // ~380 before a single gap — so on every phone the title's FittedBox was
    // quietly scaling the mark to nothing and the avatar still clipped. This
    // is the design's own phone pass ("slim the top nav right cluster so brand
    // + balance + avatar fit at 390"), and the three do not go missing: the
    // drawer already named the two with pages, it now lists the games too, and
    // the burger carries a dot while anything is unread. Same rung as the tab
    // bar, so "a phone" means one thing in this file.
    final hasIconRow = width > Breakpoints.phone;

    final unread = isLoggedIn && !hasIconRow
        ? (ref.watch(unreadNotificationsCountProvider).value ?? 0) +
              (ref.watch(unreadMessagesCountProvider).value ?? 0)
        : 0;

    final actionGap = SizedBox(
      width: isCompact ? _compactActionGap : _wideActionGap,
    );

    return Scaffold(
      drawer: isCompact ? _MainDrawer(hasIconRow: hasIconRow) : null,
      appBar: AppBar(
        backgroundColor: context.appColors.backgroundSwatch.shade500,
        // Compact windows expose the menu through a burger + drawer. Otherwise:
        // on the web the browser's own back control is enough, so we drop the
        // in-app button entirely — a null leading also frees the reserved
        // leading slot, keeping the logo flush-left. Desktop and mobile have no
        // such affordance, so they keep the back button on non-home routes.
        leading: isCompact
            ? _MenuButton(hasUnread: unread > 0)
            : kIsWeb || currentLocation == '/'
            ? null
            : const _BackButton(),
        leadingWidth: isCompact ? _compactLeadingWidth : null,
        titleSpacing: isCompact ? _compactTitleSpacing : null,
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
            actionGap,
            if (hasIconRow) ...[const MainIcons(), actionGap],
          ],
          const UserAccountButton(),
          actionGap,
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
///
/// [_hasUnread] puts a dot on it: on a phone the bell and the inbox icon are
/// behind this button rather than beside it, and a count nobody can see is no
/// count at all.
class _MenuButton extends StatelessWidget {
  const _MenuButton({this._hasUnread = false});

  final bool _hasUnread;

  @override
  Widget build(BuildContext context) {
    return Builder(
      builder: (context) => IconButton(
        icon: Badge(
          isLabelVisible: _hasUnread,
          backgroundColor: Palette.yellow,
          smallSize: 8,
          child: const Icon(Icons.menu, size: 22),
        ),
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
///
/// On a phone ([_hasIconRow] false) it is also where the bar's icon row went:
/// the notification and inbox links carry their unread counts, and the running
/// games — which have no page to link to — are listed here as they are in the
/// bar's dropdown.
class _MainDrawer extends ConsumerWidget {
  const _MainDrawer({required this._hasIconRow});

  final bool _hasIconRow;

  /// Left offset that lines the drawer wordmark up pixel-for-pixel with the app
  /// bar's logo. AppBar lays the title (the logo) out at `leadingWidth +
  /// titleSpacing`, which on a compact window is exactly what these two name —
  /// so the pair moves together and the drawer cannot drift off the bar.
  static const double _logoLeadingInset =
      _compactLeadingWidth + _compactTitleSpacing;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final currentLocation = router.routerDelegate.currentConfiguration.uri.path;
    final menu = context.t.shell.mainMenu;

    final unreadNotifications = _hasIconRow
        ? 0
        : ref.watch(unreadNotificationsCountProvider).value ?? 0;

    final unreadMessages = _hasIconRow
        ? 0
        : ref.watch(unreadMessagesCountProvider).value ?? 0;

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
        // Scrolls, because with the games listed under the links it can be
        // taller than a phone.
        child: SingleChildScrollView(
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
              // Named, because a glyph with a badge is not a name and the
              // drawer is where somebody goes looking for one.
              _DrawerLink(
                label: menu.notifications,
                count: unreadNotifications,
                isActive: currentLocation == '/notifications',
                onTap: () => go('/notifications'),
              ),
              _DrawerLink(
                label: menu.messages,
                count: unreadMessages,
                isActive: currentLocation.startsWith('/messages'),
                onTap: () => go('/messages'),
              ),
              if (!_hasIconRow) _RunningGamesSection(title: menu.runningGames),
            ],
          ),
        ),
      ),
    );
  }
}

class _DrawerLink extends StatelessWidget {
  const _DrawerLink({
    required this._label,
    required this._onTap,
    this._count = 0,
    this._isActive = false,
  });

  final String _label;
  final VoidCallback _onTap;

  /// An unread count to show beside the label; nothing is drawn for zero.
  final int _count;

  final bool _isActive;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: _onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        child: Row(
          spacing: 10,
          children: [
            Text(
              _label,
              style: context.textTheme.labelLarge?.copyWith(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: _isActive ? context.colorScheme.primary : Palette.ink,
              ),
            ),
            if (_count > 0) _CountPill(count: _count),
          ],
        ),
      ),
    );
  }
}

/// The same gold count the bar's inbox icon wears, at a size a text row can
/// carry.
class _CountPill extends StatelessWidget {
  const _CountPill({required this._count});

  final int _count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: Palette.yellow,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(_count > 99 ? '99+' : '$_count', style: AppText.badge),
    );
  }
}

/// The games the viewer is in, listed under the drawer's links on a phone.
///
/// The same tiles as the bar's dropdown, and the same behaviour: a tap closes
/// what it is in (here, the drawer) and opens the game. Absent altogether when
/// there are none — "no running games" is a fine thing for a dropdown to say
/// and noise in a navigation list.
class _RunningGamesSection extends ConsumerWidget {
  const _RunningGamesSection({required this._title});

  final String _title;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final games = ref.watch(runningGamesProvider).value;

    if (games == null || games.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: .stretch,
      children: [
        const SizedBox(height: 10),
        const Divider(height: 1),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 10),
          child: Text(_title, style: AppText.menuTitle),
        ),
        for (final game in games)
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 12, 6),
            child: RunningGameTile(gameState: game),
          ),
        const SizedBox(height: 10),
      ],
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
