import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/i18n/widgets/language_picker.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/geo/integration/providers.dart';
import 'package:playchess2earn/src/features/messages/integration/providers.dart';
import 'package:playchess2earn/src/features/notifications/integration/providers.dart';
import 'package:playchess2earn/src/features/notifications/integration/widgets.dart';
import 'package:playchess2earn/src/features/recording/integration/widgets.dart';
import 'package:playchess2earn/src/features/running_games/integration/controllers.dart';
import 'package:playchess2earn/src/features/running_games/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_icons.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_logo.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_menu.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_tab_bar.dart';
import 'package:playchess2earn/src/features/tournaments/integration/blocks.dart';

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

/// Width at which the bar can carry the nickname beside the avatar with the
/// main menu behind the burger. Measured: the compact bar spends 592 logical
/// px on the burger, the brand, the balance pill, the icon row and the gaps
/// between them, and the name slot — the avatar, the caret, the paddings and
/// the 96 the nickname itself is capped at — costs 172 more. 764, rounded up.
const double _nameFitsCompact = 768;

/// The same with the menu inline, which costs 470 more: the five links, the 24
/// between them and the brand, and the title spacing the burger's slot used to
/// stand in for. 1234, rounded up.
const double _nameFitsWide = 1240;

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
    // Signed out for certain, not merely still asking: a signed-in player's
    // bar would otherwise flash a globe while the session resolves.
    final isGuest = authUser.hasValue && authUser.value == null;
    final width = MediaQuery.sizeOf(context).width;
    // At or below this the inline nav links collapse into a burger that opens
    // a drawer.
    //
    // Measured rather than picked off a mockup, because the mockups disagree:
    // `design/styles.css:148` hides the links at 760, `design/homepage.css:764`
    // says 980, `design/notif.css:145` says 1140. The full desktop bar comes
    // to 1106 logical px before a nickname — brand 200, the five links 452 and
    // the 24 between them, the balance pill 180, the icon row 144, the avatar
    // 44, and 62 of title spacing and action gaps. The rung used to be
    // `Breakpoints.desktop`, so every window from 1025 to a real 1416 drew the
    // brand and all five labels at 0.8 of their size: the title is a
    // `FittedBox(scaleDown)` and `AppBar` serves its actions before the
    // min-width title, so the whole shortfall came quietly out of the title
    // instead of striping over it (EG-91).
    //
    // `Breakpoints.wide` is where the mockups' own trim snaps —
    // `design/notif.css:145` drops `.nav-links` at 1140 under "mid widths: the
    // full header doesn't fit — trim it" — and it leaves 74 px of slack for a
    // locale whose labels run wider than English's. An iPad in landscape is
    // well below it and keeps the drawer, which is the right call for a touch
    // device however the CSS files argue.
    final isCompact = width <= Breakpoints.wide;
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
    // The nickname beside the avatar is the bar's last-priority item, and the
    // only one whose width a player sets: unbounded, a 20-character one
    // squeezed the mark to 0.6 of its size at every window up to a real 1552.
    // The button caps it at 96 now, and it is shown only where the rest of the
    // bar has its full size and the slot to spare.
    //
    // `design/notif.css:147` hides `.av-name` in the same breath as the nav
    // links, and the menu behind the avatar still names you. A deviation from
    // `design/homepage.css:769`, which keeps the name down to a real 820 — that
    // is 683 logical px here, 81 short of carrying it, and the brand mark was
    // paying the difference.
    final hasAccountName =
        width > (isCompact ? _nameFitsCompact : _nameFitsWide);

    final unread = isLoggedIn && !hasIconRow
        ? (ref.watch(unreadNotificationsCountProvider).value ?? 0) +
              (ref.watch(unreadMessagesCountProvider).value ?? 0)
        : 0;

    final actionGap = SizedBox(
      width: isCompact ? _compactActionGap : _wideActionGap,
    );

    return Scaffold(
      drawer: isCompact
          ? _MainDrawer(hasIconRow: hasIconRow, isGuest: isGuest)
          : null,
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
          alignment: AlignmentDirectional.centerStart,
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
          // A guest has no account menu to find the language in (EG-826); a
          // signed-in player keeps it there, and the bar keeps its room.
          if (isGuest) _GuestLanguageButton(isCompact: isCompact),
          UserAccountButton(hasName: hasAccountName),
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
        // refund, which is almost always. The capture notice draws nothing
        // either: it is here so a Full table withdrawn because its screen
        // share stopped is explained on whatever page the player is on.
        child: Stack(
          children: [
            // An arena pairing reaches the player on whatever page this is:
            // the new game's first-move clock is already running.
            ArenaBoardCall(
              userId: authUser.value?.id,
              onPaired: (gameId) => router.go(GameRoute(gameId).location),
              child: child,
            ),
            const FairPlayRefundToast(),
            const CaptureWithdrawnNotice(),
          ],
        ),
      ),
      bottomNavigationBar: hasTabBar
          ? MainTabBar(location: currentLocation)
          : null,
    );
  }
}

/// A signed-out visitor's way to the language picker, beside "Sign in"
/// (EG-826). The globe alone on a compact bar, where every pixel is the
/// brand's; the globe and the current code where there is room.
class _GuestLanguageButton extends ConsumerWidget {
  const _GuestLanguageButton({required this._isCompact});

  final bool _isCompact;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final code = ref.watch(appLanguageProvider).code.toUpperCase();

    return Tooltip(
      message: context.t.common.language.title,
      child: InkWell(
        key: E2eKeys.shellLanguage,
        borderRadius: AppRadii.brMd,
        onTap: () => showLanguagePicker(context),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: _isCompact ? 6 : 10,
            vertical: 10,
          ),
          child: Row(
            mainAxisSize: .min,
            spacing: 6,
            children: [
              const Icon(
                Icons.language_rounded,
                size: 18,
                color: Palette.inkDim,
              ),
              if (!_isCompact)
                Text(
                  code,
                  style: AppText.captionStrong.copyWith(color: Palette.inkDim),
                ),
            ],
          ),
        ),
      ),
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
  const _MainDrawer({required this._hasIconRow, required this._isGuest});

  final bool _hasIconRow;

  /// Whether the viewer is signed out, and so has no account menu to change
  /// the language from: the drawer names it for them (EG-826).
  final bool _isGuest;

  /// Left offset that lines the drawer wordmark up pixel-for-pixel with the app
  /// bar's logo. AppBar lays the title (the logo) out at `leadingWidth +
  /// titleSpacing`, which on a compact window is exactly what these two name —
  /// so the pair moves together and the drawer cannot drift off the bar.
  static const double _logoLeadingInset =
      _compactLeadingWidth + _compactTitleSpacing;

  /// Material's own drawer width, kept as the cap on a wider window.
  static const double _maxWidth = 304;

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
      // At most four fifths of the window, so a clear strip of the dimmed page
      // stays beside it to tap out on: at the default 304 it left a phone a
      // 28 px sliver nobody reads as a way out (EG-838).
      width: math.min(_maxWidth, MediaQuery.sizeOf(context).width * 0.8),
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
                    // Shrinks only if the narrower panel cannot hold it
                    // beside the close button; otherwise drawn as in the bar.
                    Flexible(
                      child: FittedBox(
                        fit: .scaleDown,
                        alignment: AlignmentDirectional.centerStart,
                        child: MainLogo(),
                      ),
                    ),
                    Spacer(),
                    _DrawerCloseButton(),
                    SizedBox(width: 4),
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
              _DrawerLink(
                key: E2eKeys.navPromotions,
                label: menu.promotions,
                isActive: currentLocation.startsWith('/promotions'),
                onTap: () => go('/promotions'),
              ),
              _DrawerLink(
                label: menu.about,
                onTap: () => go(const WelcomeRoute().location),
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
              if (_isGuest)
                _DrawerLink(
                  key: E2eKeys.drawerLanguage,
                  label:
                      '${context.t.common.language.title} · '
                      '${ref.watch(appLanguageProvider).nativeName}',
                  onTap: () {
                    // The drawer goes first: the picker is a dialog over the
                    // page, not over the drawer.
                    Navigator.of(context).pop();
                    unawaited(showLanguagePicker(context));
                  },
                ),
              if (!_hasIconRow) _RunningGamesSection(title: menu.runningGames),
            ],
          ),
        ),
      ),
    );
  }
}

/// The drawer's way out, level with its wordmark: somebody who opened the menu
/// and changed their mind should not have to know about the scrim or a swipe
/// (EG-838).
class _DrawerCloseButton extends StatelessWidget {
  const _DrawerCloseButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      key: E2eKeys.drawerClose,
      icon: const Icon(Icons.close_rounded, size: 22),
      tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
      onPressed: () => Navigator.of(context).pop(),
    );
  }
}

class _DrawerLink extends StatelessWidget {
  const _DrawerLink({
    super.key,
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
