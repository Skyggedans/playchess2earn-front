import 'dart:async';

import 'package:flexible_dropdown/flexible_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_hooks/flutter_hooks.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:pc2e_responsive/pc2e_responsive.dart';
import 'package:playchess2earn/i18n/translations.g.dart';
import 'package:playchess2earn/src/app/router/providers/router.dart';
import 'package:playchess2earn/src/app/router/routes.dart';
import 'package:playchess2earn/src/core/e2e_keys.dart';
import 'package:playchess2earn/src/core/i18n/providers.dart';
import 'package:playchess2earn/src/core/i18n/widgets/language_picker.dart';
import 'package:playchess2earn/src/core/support/providers/support.dart';
import 'package:playchess2earn/src/core/telegram/providers.dart';
import 'package:playchess2earn/src/core/theme/tokens.dart';
import 'package:playchess2earn/src/core/widgets/global_ui_scale.dart';
import 'package:playchess2earn/src/features/auth/application/providers.dart';
import 'package:playchess2earn/src/features/shared/integration/widgets.dart';

/// The width at or below which the name and caret give way to the avatar.
///
/// A documented local constant rather than `Breakpoints.tablet`, which the
/// ladder sanctions where snapping would visibly hurt: the mockup hides them at
/// ≤820 and the tablet rung is 860, so snapping blanked them on exactly the 834
/// bench the design keeps them for.
///
/// Stated in the app's own logical pixels, which `GlobalUiScale` makes 1.2×
/// smaller than the window's: 820 compared against the window would hide the
/// name up to a real 984, blanking the 834 bench all over again.
const double _nameHiddenAtOrBelow = 820 / GlobalUiScale.factor;

/// The widest the nickname draws before it ellipsises. The name is the only
/// part of the app bar a player writes, and the bar's width budget belongs to
/// the design: uncapped, a 20-character nickname took 155 logical px of the
/// title's room and the brand mark was scaled down to pay for it (EG-91).
///
/// 96 holds the 12-character bench (`zugzwang_zoe`, 91) whole, and the menu
/// behind the avatar names you in full.
const double _nameSlotWidth = 96;

class UserAccountButton extends ConsumerWidget {
  const UserAccountButton({super.key, this.hasName = true});

  /// Whether the bar has room for the nickname beside the avatar. Told rather
  /// than measured, like the logo's wordmark: what is left for the name
  /// depends on what else the bar is carrying — the inline menu above all —
  /// and only the shell knows that. A window too narrow for a name in any
  /// layout still hides it on its own.
  final bool hasName;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final authUserAsync = ref.watch(authControllerProvider);

    return authUserAsync.maybeWhen(
      data: (authUser) => authUser != null
          ? FlexibleDropdown(
              animationType: .scaleY,
              animationAlignment: Alignment.topRight,
              barrierShape: .headerTrans,
              borderRadius: BorderRadius.circular(12),
              duration: const Duration(milliseconds: 200),
              overlayChild: const _UserMenuCard(),
              child: _AccountButton(
                key: E2eKeys.userAccountButton,
                nickname: authUser.nickname,
                avatarUrl: authUser.avatarUrl,
                hasName: hasName,
              ),
            )
          : _SignInButton(),
      orElse: () => _SignInButton(),
    );
  }
}

/// The signed-in trigger — avatar + nickname + caret. Matches the mockup's
/// `.avatar-btn`: a rounded navy fill (`--bg-3`) fades in while hovered.
class _AccountButton extends HookWidget {
  const _AccountButton({
    super.key,
    required this._nickname,
    this._avatarUrl,
    this._hasName = true,
  });

  final String _nickname;
  final String? _avatarUrl;
  final bool _hasName;

  @override
  Widget build(BuildContext context) {
    final isHovered = useState(false);
    final width = MediaQuery.sizeOf(context).width;
    // The mockup's phone pass strips the button's padding along with the name
    // (`tournaments-mobile.css`: `.avatar-btn { padding: 0 }`), and the phone
    // header needs those 12 px: with them the mark in the title slot was being
    // scaled away.
    final isPhone = width <= Breakpoints.phone;

    return MouseRegion(
      onEnter: (_) => isHovered.value = true,
      onExit: (_) => isHovered.value = false,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        padding: isPhone
            ? EdgeInsets.zero
            : const EdgeInsetsDirectional.fromSTEB(4, 4, 8, 4),
        decoration: BoxDecoration(
          color: isHovered.value ? Palette.navy3 : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        // Avatar only at or below [_nameHiddenAtOrBelow], as in the mockup: the
        // name and caret were crowding the app bar on a phone hard enough to
        // squeeze the brand mark out of the title slot entirely.
        child: Row(
          mainAxisSize: .min,
          spacing: 8,
          children: [
            TileAvatar(name: _nickname, imageUrl: _avatarUrl, size: 32),
            if (_hasName && width > _nameHiddenAtOrBelow) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: _nameSlotWidth),
                child: Text(
                  _nickname,
                  style: AppText.bodyBold,
                  maxLines: 1,
                  overflow: .ellipsis,
                ),
              ),
              const Icon(
                Icons.arrow_drop_down,
                size: 16,
                color: Palette.inkDim,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _UserMenuCard extends ConsumerWidget {
  const _UserMenuCard();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(routerProvider);
    final location = router.routerDelegate.currentConfiguration.uri.path;
    final menu = context.t.auth.userMenu;
    final profileLocation = const MyProfileRoute().location;
    final settingsLocation = const SettingsRoute().location;
    final walletLocation = const MyProfileTabRoute('wallet').location;
    final adminLocation = const AdminSponsorsRoute().location;
    final testMoneyLocation = const AdminTestMoneyRoute().location;
    final promotionsLocation = const PromotionsRoute().location;
    final promotionsAdminLocation = const AdminPromotionsRoute().location;
    final kickstarterAdminLocation = const AdminKickstarterRoute().location;
    final userRolesLocation = const AdminUsersRoute().location;
    final kycReviewLocation = const AdminKycRoute().location;
    final isAdmin = ref.watch(authControllerProvider).value?.isAdmin ?? false;
    final language = ref.watch(appLanguageProvider);
    // Free play only inside the Telegram Mini App (EG-849): no way to money.
    final isTelegramMiniApp = ref.watch(isTelegramMiniAppProvider);

    void close() => Navigator.of(context).pop();

    return DropdownCard(
      width: 270,
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        children: [
          _MenuRow(
            icon: Icons.person,
            label: menu.profile,
            active: location == profileLocation,
            onTap: () {
              close();
              router.go(profileLocation);
            },
          ),
          _MenuRow(icon: Icons.mail, label: menu.inbox, onTap: close),
          _MenuRow(
            icon: Icons.settings,
            label: menu.settings,
            active: location == settingsLocation,
            onTap: () {
              close();
              router.go(settingsLocation);
            },
          ),
          // The live campaigns and the player's pawns (EG-815). Here rather
          // than in the desktop bar, whose width is budgeted to the pixel.
          if (!isTelegramMiniApp)
            _MenuRow(
              key: E2eKeys.userMenuPromotions,
              icon: Icons.emoji_events,
              label: menu.promotions,
              active: location.startsWith(promotionsLocation),
              onTap: () {
                close();
                router.go(promotionsLocation);
              },
            ),
          if (isAdmin)
            _MenuRow(
              key: E2eKeys.userMenuSponsorReview,
              icon: Icons.fact_check,
              label: menu.sponsorReview,
              active: location == adminLocation,
              onTap: () {
                close();
                router.go(adminLocation);
              },
            ),
          if (isAdmin)
            _MenuRow(
              key: E2eKeys.userMenuTestMoney,
              icon: Icons.savings,
              label: menu.testMoney,
              active: location == testMoneyLocation,
              onTap: () {
                close();
                router.go(testMoneyLocation);
              },
            ),
          if (isAdmin)
            _MenuRow(
              key: E2eKeys.userMenuPromotionsAdmin,
              icon: Icons.tune,
              label: menu.promotionsAdmin,
              active: location.startsWith(promotionsAdminLocation),
              onTap: () {
                close();
                router.go(promotionsAdminLocation);
              },
            ),
          // The Kickstarter campaign and its creator program (EG-875).
          if (isAdmin)
            _MenuRow(
              key: E2eKeys.userMenuKickstarterAdmin,
              icon: Icons.rocket_launch_outlined,
              label: menu.kickstarterAdmin,
              active: location.startsWith(kickstarterAdminLocation),
              onTap: () {
                close();
                router.go(kickstarterAdminLocation);
              },
            ),
          // Granting and revoking ADMIN and MODERATOR (EG-827).
          if (isAdmin)
            _MenuRow(
              key: E2eKeys.userMenuUserRoles,
              icon: Icons.admin_panel_settings,
              label: menu.userRoles,
              active: location == userRolesLocation,
              onTap: () {
                close();
                router.go(userRolesLocation);
              },
            ),
          // The identity review queue (EG-844).
          if (isAdmin)
            _MenuRow(
              key: E2eKeys.userMenuKycReview,
              icon: Icons.badge,
              label: menu.kycReview,
              active: location == kycReviewLocation,
              onTap: () {
                close();
                router.go(kycReviewLocation);
              },
            ),
          const _MenuDivider(),
          // One way to the money (EG-813): the Wallet tab, whose balance card
          // carries Add funds and Withdraw and whose cards hold the history.
          // It replaced three rows that opened those modals one by one.
          if (!isTelegramMiniApp) ...[
            _MenuRow(
              key: E2eKeys.userMenuWallet,
              icon: Icons.account_balance_wallet,
              label: menu.wallet,
              active: location == walletLocation,
              onTap: () {
                close();
                router.go(walletLocation);
              },
            ),
            const _MenuDivider(),
          ],
          // The language the site is in, named in itself, and the way to
          // another (EG-804). The picker opens over the page, not the menu:
          // the menu's own route is gone by then, so it is shown from the
          // navigator's context, which outlives it.
          _MenuRow(
            key: E2eKeys.userMenuLanguage,
            icon: Icons.translate,
            label: '${menu.language} · ${language.nativeName}',
            onTap: () {
              final navigator = Navigator.of(context);

              navigator.pop();
              unawaited(showLanguagePicker(navigator.context));
            },
          ),
          // The chat from any page, the game included, where the floating
          // button is kept out of the way of the board.
          _MenuRow(
            key: E2eKeys.userMenuSupport,
            icon: Icons.support_agent,
            label: menu.helpSupport,
            onTap: () {
              close();
              unawaited(ref.read(supportContactProvider).contact());
            },
          ),
          _MenuRow(
            icon: Icons.logout,
            label: menu.signOut,
            onTap: () async {
              close();
              await ref.read(authControllerProvider.notifier).signOut();

              // Leave any private page for home on a deliberate sign-out — the
              // router guard would bounce us anyway, but going home directly
              // avoids the "please sign in" prompt meant for forced logouts.
              router.go(const HomeRoute().location);
            },
          ),
        ],
      ),
    );
  }
}

class _MenuDivider extends StatelessWidget {
  const _MenuDivider();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 1,
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
      color: Palette.line,
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    super.key,
    required this._icon,
    required this._label,
    required this._onTap,
    this._active = false,
  });

  final IconData _icon;
  final String _label;
  final VoidCallback _onTap;
  final bool _active;

  @override
  Widget build(BuildContext context) {
    final foreground = _active ? Palette.onPrimary : Palette.ink;

    return InkWell(
      borderRadius: BorderRadius.circular(9),
      hoverColor: Palette.navy3,
      onTap: _onTap,
      child: Ink(
        decoration: _active
            ? BoxDecoration(
                gradient: primaryGradient,
                borderRadius: BorderRadius.circular(9),
              )
            : null,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        child: Row(
          spacing: 12,
          children: [
            Icon(
              _icon,
              size: 18,
              color: _active ? Palette.onPrimary : Palette.yellow,
            ),
            Flexible(
              child: Text(
                _label,
                overflow: .ellipsis,
                style: AppText.bodyBold.copyWith(color: foreground),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SignInButton extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return TextButton.icon(
      key: E2eKeys.signInEntry,
      icon: const Icon(Icons.login),
      label: Text(context.t.auth.signIn.signIn),
      onPressed: () {
        const SignInRoute().go(context);
      },
    );
  }
}
