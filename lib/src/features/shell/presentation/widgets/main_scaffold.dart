import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_context_dtx/flutter_context_dtx.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_ui_kit/pc2e_ui_kit.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/utils/extensions.dart';
import 'package:playchess2earn/src/core/utils/platform.dart'
    if (dart.library.js_interop) 'package:playchess2earn/src/core/utils/platform_web.dart';
import 'package:playchess2earn/src/features/auth/integration/prompts.dart';
import 'package:playchess2earn/src/features/auth/integration/widgets.dart';
import 'package:playchess2earn/src/features/shared/application/current_user_provider.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/balance_pill.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_icons.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_logo.dart';
import 'package:playchess2earn/src/features/shell/presentation/widgets/main_menu.dart';

class MainScaffold extends ConsumerWidget {
  const MainScaffold({super.key, required this.child});

  final Widget child;

  /// Below this width the wordmark (pawn + label) is dropped so it can't collide
  /// with the balance pill / action icons on a phone.
  static const double _logoCollapseWidth = 650;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // A signed-out user bounced off a protected route: open the sign-in dialog
    // over home. Watched (not listened) so it fires whether the flag was raised
    // before or after this build; pushed in the post-frame so navigation runs
    // after the frame settles, and consumed so it opens only once.
    if (ref.watch(signInPromptProvider)) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || !ref.read(signInPromptProvider)) return;

        ref.read(signInPromptProvider.notifier).consume();
        const SignInRoute().push<void>(context);
      });
    }

    final router = ref.watch(routerProvider);
    final currentLocation = router.routerDelegate.currentConfiguration.uri.path;
    final authUser = ref.watch(currentUserProvider);
    final isLoggedIn = authUser.value != null;
    final width = MediaQuery.sizeOf(context).width;
    // At or below the tablet breakpoint the inline nav links collapse into a
    // burger that opens a drawer.
    final isCompact = width <= AppBreakpoints.tablet;
    final showLogo = width > _logoCollapseWidth;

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
              if (showLogo) const MainLogo(),
              if (!isCompact) const MainMenu(),
            ],
          ),
        ),
        // Taller than the default toolbar for more breathing room around the
        // nav / avatar, but short of the mockup's full 72px header.
        toolbarHeight: 56,
        actions: [
          if (isLoggedIn) ...[
            const BalancePill(),
            const Spacer10(),
            const MainIcons(),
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
        child: child,
      ),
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
              onTap: () => Navigator.of(context).pop(),
            ),
            _DrawerLink(
              label: menu.players,
              isActive: currentLocation == '/players',
              onTap: () => go('/players'),
            ),
            _DrawerLink(
              label: menu.tournaments,
              onTap: () => Navigator.of(context).pop(),
            ),
            _DrawerLink(
              label: menu.watch,
              onTap: () => Navigator.of(context).pop(),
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
